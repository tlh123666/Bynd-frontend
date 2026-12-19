#import "BYNDBandPlugin.h"
#import <TargetConditionals.h>

// Flutter may pass nil on cancel during hot restart. Route by channel, never
// by the listen arguments, so a workout cannot cancel a waveform recording.
@interface BYNDStreamHandler : NSObject <FlutterStreamHandler>
@property(nonatomic, copy) void (^listen)(id, FlutterEventSink);
@property(nonatomic, copy) void (^cancel)(void);
@end

@implementation BYNDStreamHandler
- (FlutterError *)onListenWithArguments:(id)arguments eventSink:(FlutterEventSink)events {
    if (self.listen) self.listen(arguments, events);
    else events([FlutterError errorWithCode:@"unsupported_platform" message:@"Use an iPhone to connect a band." details:nil]);
    return nil;
}
- (FlutterError *)onCancelWithArguments:(id)arguments {
    if (self.cancel) self.cancel();
    return nil;
}
@end

#if TARGET_OS_SIMULATOR

@implementation BYNDBandPlugin {
    FlutterMethodChannel *_methods;
    FlutterEventChannel *_heartEvents;
    FlutterEventChannel *_workoutEvents;
}

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    [registrar publish:[[self alloc] initWithMessenger:registrar.messenger]];
}

- (instancetype)initWithMessenger:(NSObject<FlutterBinaryMessenger> *)messenger {
    self = [super init];
    if (!self) return nil;
    _methods = [FlutterMethodChannel methodChannelWithName:@"com.bynd/device_management" binaryMessenger:messenger];
    _heartEvents = [FlutterEventChannel eventChannelWithName:@"com.bynd/heart_events" binaryMessenger:messenger];
    _workoutEvents = [FlutterEventChannel eventChannelWithName:@"com.bynd/workout_pulse" binaryMessenger:messenger];
    [_heartEvents setStreamHandler:[BYNDStreamHandler new]];
    [_workoutEvents setStreamHandler:[BYNDStreamHandler new]];
    [_methods setMethodCallHandler:^(FlutterMethodCall *call, FlutterResult result) {
        if ([@[@"close", @"stopScan", @"stopHeartRecording"] containsObject:call.method]) {
            result(nil);
        } else if ([call.method isEqualToString:@"capabilities"]) {
            result(@{});
        } else {
            result([FlutterError errorWithCode:@"unsupported_platform" message:@"Use an iPhone to connect a band." details:nil]);
        }
    }];
    return self;
}

- (void)detachFromEngineForRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    [_methods setMethodCallHandler:nil];
    [_heartEvents setStreamHandler:nil];
    [_workoutEvents setStreamHandler:nil];
}
@end

#else

#import <CoreBluetooth/CoreBluetooth.h>
#include <math.h>
#import "../Vendor/V8/BleSDK_V8.h"

typedef NS_ENUM(NSUInteger, BYNDBandOperation) {
    BYNDBandIdle,
    BYNDBandScan,
    BYNDBandConnect,
    BYNDBandStatus,
    BYNDBandSleep,
    BYNDBandHistory,
    BYNDBandExercise,
    BYNDBandSteps,
    BYNDBandPPG,
    BYNDBandSpO2,
    BYNDBandRestart,
    BYNDBandSetting,
};

static const NSUInteger BYNDHistoryPageSize = 50;
static const NSUInteger BYNDHistoryRecordLimit = 10000;
static const NSTimeInterval BYNDCaptureClockTolerance = 120;

static FlutterError *BYNDError(NSString *code, NSString *message) {
    return [FlutterError errorWithCode:code message:message details:nil];
}

static NSString *BYNDText(id value) {
    if (![value isKindOfClass:NSString.class]) return nil;
    NSString *text = [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return text.length ? text : nil;
}

static NSNumber *BYNDNumber(id value) {
    if ([value isKindOfClass:NSNumber.class]) {
        if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID() || !isfinite([value doubleValue])) return nil;
        return value;
    }
    NSString *text = BYNDText(value);
    if (!text) return nil;
    NSScanner *scanner = [NSScanner scannerWithString:text];
    double number;
    return [scanner scanDouble:&number] && scanner.isAtEnd && isfinite(number) ? @(number) : nil;
}

static NSString *BYNDIdentity(NSString *value) {
    NSString *serial = BYNDText(value);
    NSString *upper = serial.uppercaseString;
    if (!upper || [upper rangeOfString:@"^(?:[0-9A-F]{12}|(?:[0-9A-F]{2}:){5}[0-9A-F]{2}|(?:[0-9A-F]{2}-){5}[0-9A-F]{2})$" options:NSRegularExpressionSearch].location == NSNotFound) return serial;
    return [[upper stringByReplacingOccurrencesOfString:@":" withString:@""] stringByReplacingOccurrencesOfString:@"-" withString:@""];
}

static NSString *BYNDHardwareMAC(id value) {
    NSString *mac = BYNDText(value).uppercaseString;
    NSString *identity = BYNDIdentity(mac);
    if (identity.length != 12 || [identity isEqualToString:@"000000000000"] || [identity isEqualToString:@"FFFFFFFFFFFF"]) return nil;
    if ([identity rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEF"].invertedSet].location != NSNotFound) return nil;
    return mac;
}

static NSString *BYNDWallTime(NSString *value) {
    return [[value stringByReplacingOccurrencesOfString:@"." withString:@"-"] stringByReplacingOccurrencesOfString:@"T" withString:@" "];
}

@interface BYNDBandPlugin () <CBCentralManagerDelegate, CBPeripheralDelegate>
@property(nonatomic, strong) FlutterMethodChannel *methods;
@property(nonatomic, strong) FlutterEventChannel *heartEvents;
@property(nonatomic, strong) FlutterEventChannel *workoutEvents;
@property(nonatomic, copy) FlutterEventSink workoutSink;
@property(nonatomic, strong) NSTimer *workoutTimer;
@property(nonatomic, copy) FlutterEventSink heartSink;
@property(nonatomic, strong) CBCentralManager *central;
@property(nonatomic, strong) CBPeripheral *band;
@property(nonatomic, strong) CBCharacteristic *writeCharacteristic;
@property(nonatomic, strong) CBCharacteristic *notifyCharacteristic;
@property(nonatomic, strong) NSMutableDictionary<NSString *, CBPeripheral *> *discovered;
@property(nonatomic, strong) NSMutableDictionary<NSString *, NSDictionary *> *scanRows;
@property(nonatomic, strong) NSMutableSet<NSUUID *> *disconnecting;
@property(nonatomic) BOOL waitingForDisconnect;
@property(nonatomic, copy) NSString *gattTimeoutCode;
@property(nonatomic, strong) NSMutableArray<NSData *> *outbox;
@property(nonatomic) BOOL writing;
@property(nonatomic) BOOL ready;
@property(nonatomic) BOOL clockSet;
@property(nonatomic) BOOL waitingForBluetooth;
@property(nonatomic) BOOL bluetoothWasUnavailable;
@property(nonatomic) BYNDBandOperation operation;
@property(nonatomic) NSUInteger generation;
@property(nonatomic, copy) FlutterResult callback;
@property(nonatomic, strong) NSTimer *timeout;
@property(nonatomic, copy) NSString *settingKind;
@property(nonatomic, copy) NSDictionary *settingValues;
@property(nonatomic) DATATYPE_V8 settingReply;
@property(nonatomic, strong) NSTimer *captureTimer;
@property(nonatomic, strong) NSUUID *requestedID;
@property(nonatomic, copy) NSString *expectedSerial;
@property(nonatomic, copy) NSString *serial;
@property(nonatomic, copy) NSString *firmware;
@property(nonatomic, strong) NSNumber *battery;
@property(nonatomic) DATATYPE_V8 statusReply;
@property(nonatomic, strong) NSArray<NSNumber *> *historyTypes;
@property(nonatomic, strong) NSMutableDictionary<NSString *, NSArray *> *history;
@property(nonatomic, strong) NSMutableArray<NSDictionary *> *historyRows;
@property(nonatomic, strong) NSArray<NSArray<NSString *> *> *ppgWindows;
@property(nonatomic) NSUInteger historyIndex;
@property(nonatomic) NSUInteger historyPackets;
@property(nonatomic) BOOL completeHistory;
@property(nonatomic) NSTimeInterval historyDeadline;
@property(nonatomic) NSInteger captureSeconds;
@property(nonatomic) NSTimeInterval captureRequested;
@property(nonatomic) NSTimeInterval firstWave;
@property(nonatomic) NSTimeInterval lastWave;
@property(nonatomic) NSUInteger sampleCount;
@property(nonatomic) NSInteger lastPacketID;
@property(nonatomic) NSUInteger packetsReceived;
@property(nonatomic) NSUInteger packetsLost;
@property(nonatomic) NSUInteger startRetries;
@property(nonatomic) BOOL explicitPPG;
@property(nonatomic) DATATYPE_V8 waveformType;
@property(nonatomic) NSUInteger spo2Readings;
@property(nonatomic, strong) NSNumber *lastSpo2;
@property(nonatomic, strong) NSNumber *lastSpo2HeartRate;
@end

@implementation BYNDBandPlugin

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    [registrar publish:[[self alloc] initWithMessenger:registrar.messenger]];
}

- (instancetype)initWithMessenger:(NSObject<FlutterBinaryMessenger> *)messenger {
    self = [super init];
    if (!self) return nil;
    _discovered = [NSMutableDictionary dictionary];
    _scanRows = [NSMutableDictionary dictionary];
    _disconnecting = [NSMutableSet set];
    _outbox = [NSMutableArray array];
    _methods = [FlutterMethodChannel methodChannelWithName:@"com.bynd/device_management" binaryMessenger:messenger];
    _heartEvents = [FlutterEventChannel eventChannelWithName:@"com.bynd/heart_events" binaryMessenger:messenger];
    _workoutEvents = [FlutterEventChannel eventChannelWithName:@"com.bynd/workout_pulse" binaryMessenger:messenger];
    __weak typeof(self) weakSelf = self;
    BYNDStreamHandler *heart = [BYNDStreamHandler new];
    heart.listen = ^(id arguments, FlutterEventSink events) { weakSelf.heartSink = events; };
    heart.cancel = ^{
        weakSelf.heartSink = nil;
        [weakSelf cancelPPG];
    };
    [_heartEvents setStreamHandler:heart];
    BYNDStreamHandler *workout = [BYNDStreamHandler new];
    workout.listen = ^(id arguments, FlutterEventSink events) {
        [weakSelf listenForWorkout:arguments eventSink:events];
    };
    workout.cancel = ^{ [weakSelf stopWorkoutPulse]; };
    [_workoutEvents setStreamHandler:workout];
    [_methods setMethodCallHandler:^(FlutterMethodCall *call, FlutterResult result) {
        BYNDBandPlugin *plugin = weakSelf;
        if (plugin) [plugin handleCall:call result:result];
        else result(BYNDError(@"disposed", @"The band driver was closed."));
    }];
    return self;
}

- (void)detachFromEngineForRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self.heartSink = nil;
    [self closeBand];
    self.central.delegate = nil;
    [self.methods setMethodCallHandler:nil];
    [self.heartEvents setStreamHandler:nil];
    [self.workoutEvents setStreamHandler:nil];
}

- (void)listenForWorkout:(id)arguments eventSink:(FlutterEventSink)events {
    if (![arguments isKindOfClass:NSDictionary.class] || !BYNDText(arguments[@"deviceId"])) {
        events(BYNDError(@"invalid_device", @"Missing workout device."));
        return;
    }
    NSString *serial = BYNDText(arguments[@"serialNumber"]);
    if (self.operation != BYNDBandIdle || self.workoutSink) {
        events(BYNDError(@"busy", @"Band in use."));
    } else if (!self.ready || ![self.band.identifier.UUIDString isEqual:arguments[@"deviceId"]]) {
        events(BYNDError(@"disconnected", @"Band not connected."));
    } else if (!serial || !self.serial || ![BYNDIdentity(serial) isEqualToString:BYNDIdentity(self.serial)]) {
        events(BYNDError(@"identity_mismatch", @"Wrong band."));
    } else {
        self.workoutSink = events;
        [self send:[[BleSDK_V8 sharedManager] RealTimeDataWithType:1]];
        __weak typeof(self) weakSelf = self;
        self.workoutTimer = [NSTimer scheduledTimerWithTimeInterval:55 repeats:YES block:^(NSTimer *timer) {
            [weakSelf send:[[BleSDK_V8 sharedManager] manualMeasurementWithDataType:heartRateData_V8 measurementTime:60 open:YES]];
        }];
        [self.workoutTimer fire];
    }
}

- (void)stopWorkoutPulse {
    [self.workoutTimer invalidate];
    self.workoutTimer = nil;
    if (!self.workoutSink) return;
    self.workoutSink = nil;
    if (self.ready && self.band.state == CBPeripheralStateConnected) {
        [self send:[[BleSDK_V8 sharedManager] manualMeasurementWithDataType:heartRateData_V8 measurementTime:60 open:NO]];
        [self send:[[BleSDK_V8 sharedManager] RealTimeDataWithType:0]];
    }
}

- (void)handleCall:(FlutterMethodCall *)call result:(FlutterResult)result {
    NSString *method = call.method;
    if ([method isEqualToString:@"capabilities"]) {
        result(@{@"scan": @YES, @"connect": @YES, @"readStatus": @YES, @"readSleepHistory": @YES,
                 @"readHeartHistory": @YES, @"readExerciseHistory": @YES, @"readStepsHistory": @YES,
                 @"heartRecording": @YES, @"onDemandSpo2": @YES,
                 @"electricalECG": @NO, @"restart": @YES, @"eraseUnsyncedData": @NO, @"installFirmware": @NO});
        return;
    }
    if ([method isEqualToString:@"stopScan"]) {
        if (self.operation == BYNDBandScan) [self finishScan];
        result(nil);
        return;
    }
    if ([method isEqualToString:@"stopHeartRecording"]) {
        [self cancelPPG];
        result(nil);
        return;
    }
    if ([method isEqualToString:@"close"]) {
        [self closeBand];
        result(nil);
        return;
    }
    if ([method isEqualToString:@"eraseUnsyncedData"]) {
        result(BYNDError(@"unsupported_operation", @"The V8 history deletion mode erases the entire category."));
        return;
    }
    if ([method isEqualToString:@"installFirmware"]) {
        result(BYNDError(@"unsupported_operation", @"The bundled V8 SDK does not expose a firmware installation API."));
        return;
    }
    NSDictionary *args = [call.arguments isKindOfClass:NSDictionary.class] ? call.arguments : @{};
    NSString *transportID = BYNDText(args[@"deviceId"]);
    NSUUID *identifier = transportID ? [[NSUUID alloc] initWithUUIDString:transportID] : nil;
    if ([method isEqualToString:@"disconnect"]) {
        if (identifier && [self.band.identifier isEqual:identifier]) [self closeBand];
        result(nil);
        return;
    }

    NSDictionary<NSString *, NSNumber *> *operations = @{
        @"scanDevices": @(BYNDBandScan), @"connect": @(BYNDBandConnect), @"readStatus": @(BYNDBandStatus),
        @"readSleepHistory": @(BYNDBandSleep), @"readHeartHistory": @(BYNDBandHistory),
        @"readExerciseHistory": @(BYNDBandExercise),
        @"readStepsHistory": @(BYNDBandSteps),
        @"startHeartRecording": @(BYNDBandPPG), @"startOnDemandSpo2": @(BYNDBandSpO2),
        @"restart": @(BYNDBandRestart), @"bandSetting": @(BYNDBandSetting),
    };
    NSNumber *operation = operations[method];
    if (!operation) {
        result(FlutterMethodNotImplemented);
        return;
    }
    if (self.workoutSink || self.operation != BYNDBandIdle) {
        result(BYNDError(@"busy", @"A band operation is already running."));
        return;
    }
    BYNDBandOperation next = operation.unsignedIntegerValue;
    NSString *serial = BYNDText(args[@"serialNumber"]);
    if (next != BYNDBandScan && (!identifier || (next != BYNDBandConnect && !serial))) {
        result(BYNDError(@"invalid_device", @"Select the linked band on this iPhone."));
        return;
    }
    NSNumber *duration = BYNDNumber(args[@"durationSeconds"]);
    NSInteger seconds = duration ? duration.integerValue : 30;
    if (next == BYNDBandPPG && ((args[@"durationSeconds"] && (!duration || duration.doubleValue != seconds)) ||
                                seconds < 30 || seconds > 60)) {
        result(BYNDError(@"capture_failed", @"The PPG capture could not be started."));
        return;
    }
    if (next == BYNDBandSetting) {
        if (![@[@"profile", @"pressure", @"auto1", @"auto2", @"auto3", @"auto4"] containsObject:args[@"kind"]] ||
            (args[@"values"] && ![args[@"values"] isKindOfClass:NSDictionary.class])) {
            result(BYNDError(@"invalid_setting", @"Invalid setting."));
            return;
        }
        for (id value in [args[@"values"] allValues]) {
            if (![value isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID() ||
                [value doubleValue] != [value intValue]) {
                result(BYNDError(@"invalid_setting", @"Expected integer setting values."));
                return;
            }
        }
        self.settingKind = args[@"kind"];
        self.settingValues = args[@"values"];
    }
    self.statusReply = DataError_V8;
    self.settingReply = DataError_V8;
    self.operation = next;
    self.callback = result;
    self.requestedID = identifier;
    self.expectedSerial = next == BYNDBandConnect ? nil : serial;
    self.captureSeconds = seconds;
    self.historyDeadline = [self now] + 110;
    if (next == BYNDBandScan) {
        [self.scanRows removeAllObjects];
        [self.discovered removeAllObjects];
    }
    self.waitingForBluetooth = YES;
    [self after:25 block:^{ [self fail:@"connection_timeout" message:@"Bluetooth did not become available."]; }];
    if (!self.central) self.central = [[CBCentralManager alloc] initWithDelegate:self queue:nil];
    [self useBluetoothIfReady];
}

// Timers and delegate callbacks run on the same main queue as the channels.
- (void)after:(NSTimeInterval)seconds block:(void (^)(void))action {
    [self.timeout invalidate];
    self.timeout = [NSTimer scheduledTimerWithTimeInterval:seconds repeats:NO block:^(NSTimer *timer) { action(); }];
}

- (void)complete:(id)value {
    FlutterResult result = self.callback;
    self.callback = nil;
    self.settingKind = nil;
    self.settingValues = nil;
    self.settingReply = DataError_V8;
    ++self.generation; // Invalidate any pending file I/O before allowing a retry.
    self.operation = BYNDBandIdle;
    self.waitingForBluetooth = NO;
    self.waitingForDisconnect = NO;
    self.statusReply = DataError_V8;
    [self.timeout invalidate];
    self.timeout = nil;
    self.historyTypes = nil;
    self.history = nil;
    self.historyRows = nil;
    self.ppgWindows = nil;
    if (result) result(value);
}

- (NSTimeInterval)now {
    return NSProcessInfo.processInfo.systemUptime;
}

- (void)fail:(NSString *)code message:(NSString *)message {
    if (self.operation == BYNDBandPPG && self.captureTimer) {
        [self finishPPG:@"ecg_failed" code:code];
        return;
    }
    if (self.operation == BYNDBandSpO2 && self.captureRequested > 0) [self stopSpO2];
    if (self.operation == BYNDBandScan && self.central.isScanning) [self.central stopScan];
    [self complete:BYNDError(code, message)];
}

- (void)closeBand {
    [self cancelPPG];
    if (self.operation != BYNDBandIdle) [self fail:@"cancelled" message:@"The band operation was cancelled."];
    [self detachBand];
    [self.scanRows removeAllObjects];
    [self.discovered removeAllObjects];
}

- (void)detachBand {
    [self stopWorkoutPulse];
    CBPeripheral *band = self.band;
    self.band = nil;
    self.ready = NO;
    self.clockSet = NO;
    self.notifyCharacteristic = nil;
    self.writeCharacteristic = nil;
    self.writing = NO;
    [self.outbox removeAllObjects];
    if (band) {
        band.delegate = nil;
        if (self.central.state == CBManagerStatePoweredOn && band.state != CBPeripheralStateDisconnected) {
            [self.disconnecting addObject:band.identifier];
            [self.central cancelPeripheralConnection:band];
        }
    }
}

- (void)useBluetoothIfReady {
    if (!self.waitingForBluetooth) return;
    switch (self.central.state) {
        case CBManagerStateUnknown:
        case CBManagerStateResetting: return;
        case CBManagerStateUnauthorized:
            [self fail:@"permission_denied" message:@"Allow Bluetooth access in Settings."];
            return;
        case CBManagerStatePoweredOff:
            [self fail:@"bluetooth_off" message:@"Turn Bluetooth on to connect the band."];
            return;
        case CBManagerStateUnsupported:
            [self fail:@"bluetooth_unavailable" message:@"Bluetooth LE is unavailable."];
            return;
        case CBManagerStatePoweredOn: break;
    }
    self.waitingForBluetooth = NO;
    if (self.operation == BYNDBandScan) {
        // Follow the vendor's unfiltered discovery and verify FFF0 and the
        // hardware MAC after the user selects a peripheral.
        [self.central scanForPeripheralsWithServices:nil options:nil];
        [self after:8 block:^{ [self finishScan]; }];
        return;
    }
    [self connectRequestedBand];
}

- (void)finishScan {
    if (self.central.isScanning) [self.central stopScan];
    NSArray *rows = [self.scanRows.allValues sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *left, NSDictionary *right) {
        return [right[@"rssi"] compare:left[@"rssi"]];
    }];
    [self complete:rows];
}

- (void)connectRequestedBand {
    if ([self.band.identifier isEqual:self.requestedID] && self.ready && self.band.state == CBPeripheralStateConnected) {
        [self readIdentity];
        return;
    }
    NSString *uuid = self.requestedID.UUIDString;
    CBPeripheral *candidate = self.discovered[uuid] ?: [self.central retrievePeripheralsWithIdentifiers:@[self.requestedID]].firstObject;
    if (!candidate) {
        [self fail:@"disconnected" message:@"Scan for the band on this iPhone again."];
        return;
    }
    if ([self.disconnecting containsObject:candidate.identifier]) {
        self.waitingForDisconnect = YES;
        [self after:5 block:^{ [self fail:@"connection_timeout" message:@"The band is still disconnecting. Try again shortly."]; }];
        return;
    }
    [self detachBand];
    self.band = candidate;
    self.gattTimeoutCode = @"connection_timeout";
    candidate.delegate = self;
    [self after:self.operation == BYNDBandPPG ? 12 : 20 block:^{
        // Keep one overall deadline but report the stage that stalled.
        NSString *code = self.gattTimeoutCode;
        [self detachBand];
        [self fail:code message:@"The band did not respond in time."];
    }];
    if (candidate.state == CBPeripheralStateConnected) {
        [self discoverBandServices:candidate];
    } else {
        [self.central connectPeripheral:candidate options:nil];
    }
}

- (void)centralManagerDidUpdateState:(CBCentralManager *)central {
    if (central.state == CBManagerStatePoweredOff || central.state == CBManagerStateUnauthorized ||
        central.state == CBManagerStateResetting) {
        self.bluetoothWasUnavailable = YES;
    } else if (central.state == CBManagerStatePoweredOn && self.bluetoothWasUnavailable) {
        self.bluetoothWasUnavailable = NO;
        [self.methods invokeMethod:@"bandBluetoothReady" arguments:nil];
    }
    if (self.waitingForBluetooth) {
        [self useBluetoothIfReady];
    } else if (central.state != CBManagerStatePoweredOn) {
        if (self.ready) [self.methods invokeMethod:@"bandDisconnected" arguments:self.band.identifier.UUIDString];
        [self detachBand];
        [self.disconnecting removeAllObjects];
        if (self.operation != BYNDBandIdle) {
            [self fail:@"disconnected" message:@"The band connection was lost."];
        }
    }
}

- (void)centralManager:(CBCentralManager *)central didDiscoverPeripheral:(CBPeripheral *)peripheral
      advertisementData:(NSDictionary<NSString *, id> *)advertisementData RSSI:(NSNumber *)RSSI {
    if (self.operation != BYNDBandScan || RSSI.integerValue == 127) return;
    if ([advertisementData[CBAdvertisementDataIsConnectable] isEqual:@NO]) return;
    NSString *name = BYNDText(advertisementData[CBAdvertisementDataLocalNameKey]) ?: BYNDText(peripheral.name);
    if (!name) {
        NSArray *services = advertisementData[CBAdvertisementDataServiceUUIDsKey];
        if (![services containsObject:[CBUUID UUIDWithString:@"FFF0"]]) return;
        name = @"BYND ONE";
    }
    NSString *identifier = peripheral.identifier.UUIDString;
    self.discovered[identifier] = peripheral;
    self.scanRows[identifier] = @{@"deviceId": identifier, @"name": name, @"rssi": RSSI};
}

- (void)centralManager:(CBCentralManager *)central didConnectPeripheral:(CBPeripheral *)peripheral {
    if (peripheral != self.band) return;
    [self discoverBandServices:peripheral];
}

- (void)discoverBandServices:(CBPeripheral *)peripheral {
    self.gattTimeoutCode = @"service_discovery_failed";
    [peripheral discoverServices:@[[CBUUID UUIDWithString:@"FFF0"]]];
}

- (void)centralManager:(CBCentralManager *)central didFailToConnectPeripheral:(CBPeripheral *)peripheral error:(NSError *)error {
    if (peripheral != self.band || [self.disconnecting containsObject:peripheral.identifier]) {
        [self disconnected:peripheral];
        return;
    }
    [self detachBand];
    [self fail:@"connection_failed" message:@"Could not establish the Bluetooth connection."];
}

- (void)centralManager:(CBCentralManager *)central didDisconnectPeripheral:(CBPeripheral *)peripheral error:(NSError *)error {
    [self disconnected:peripheral];
}

- (void)disconnected:(CBPeripheral *)peripheral {
    if ([self.disconnecting containsObject:peripheral.identifier]) {
        [self.disconnecting removeObject:peripheral.identifier];
        if (self.waitingForDisconnect && [self.requestedID isEqual:peripheral.identifier]) {
            self.waitingForDisconnect = NO;
            [self connectRequestedBand];
        }
        return;
    }
    if (peripheral != self.band) return;
    if (self.ready) [self.methods invokeMethod:@"bandDisconnected" arguments:peripheral.identifier.UUIDString];
    [self detachBand];
    if (self.operation != BYNDBandIdle && self.operation != BYNDBandScan) {
        [self fail:@"disconnected" message:@"The band connection was lost."];
    }
}

- (void)peripheral:(CBPeripheral *)peripheral didDiscoverServices:(NSError *)error {
    if (peripheral != self.band) return;
    if (error) {
        [self detachBand];
        [self fail:@"service_discovery_failed" message:@"Could not discover band services."];
        return;
    }
    for (CBService *service in peripheral.services) {
        if ([service.UUID isEqual:[CBUUID UUIDWithString:@"FFF0"]]) {
            self.gattTimeoutCode = @"characteristic_discovery_failed";
            [peripheral discoverCharacteristics:@[[CBUUID UUIDWithString:@"FFF6"], [CBUUID UUIDWithString:@"FFF7"]] forService:service];
            return;
        }
    }
    [self incompatibleBand];
}

- (void)peripheral:(CBPeripheral *)peripheral didDiscoverCharacteristicsForService:(CBService *)service error:(NSError *)error {
    if (peripheral != self.band) return;
    if (error) {
        [self detachBand];
        [self fail:@"characteristic_discovery_failed" message:@"Could not discover the band characteristics."];
        return;
    }
    for (CBCharacteristic *characteristic in service.characteristics) {
        if ([characteristic.UUID isEqual:[CBUUID UUIDWithString:@"FFF6"]]) self.writeCharacteristic = characteristic;
        if ([characteristic.UUID isEqual:[CBUUID UUIDWithString:@"FFF7"]]) self.notifyCharacteristic = characteristic;
    }
    CBCharacteristicProperties write = CBCharacteristicPropertyWrite | CBCharacteristicPropertyWriteWithoutResponse;
    CBCharacteristicProperties notify = CBCharacteristicPropertyNotify | CBCharacteristicPropertyIndicate;
    if (!(self.writeCharacteristic.properties & write) || !(self.notifyCharacteristic.properties & notify)) {
        [self detachBand];
        [self fail:@"characteristic_missing" message:@"The required write or notification characteristic is unavailable."];
        return;
    }
    self.gattTimeoutCode = @"notification_failed";
    [peripheral setNotifyValue:YES forCharacteristic:self.notifyCharacteristic];
}

- (void)peripheral:(CBPeripheral *)peripheral didUpdateNotificationStateForCharacteristic:(CBCharacteristic *)characteristic error:(NSError *)error {
    if (peripheral != self.band || characteristic != self.notifyCharacteristic) return;
    if (error || !characteristic.isNotifying) {
        [self detachBand];
        [self fail:@"notification_failed" message:@"Could not subscribe to band notifications."];
        return;
    }
    if (self.ready) return; // A duplicate subscription callback must not restart the identity check.
    self.ready = YES;
    [self readIdentity];
}

- (void)incompatibleBand {
    [self detachBand];
    [self fail:@"unsupported_device" message:@"The band does not expose the BYND V8 Bluetooth service."];
}

- (void)send:(NSData *)command {
    if (!self.ready || command.length == 0) return;
    [self.outbox addObject:command];
    [self drainWrites];
}

- (void)drainWrites {
    if (!self.ready || self.writing || !self.writeCharacteristic) return;
    const BOOL withResponse = (self.writeCharacteristic.properties & CBCharacteristicPropertyWrite) != 0;
    while (self.outbox.count && (withResponse || self.band.canSendWriteWithoutResponse)) {
        NSData *command = self.outbox.firstObject;
        [self.outbox removeObjectAtIndex:0];
        self.writing = withResponse;
        [self.band writeValue:command forCharacteristic:self.writeCharacteristic
                         type:withResponse ? CBCharacteristicWriteWithResponse : CBCharacteristicWriteWithoutResponse];
        if (withResponse) return;
    }
}

- (void)peripheralIsReadyToSendWriteWithoutResponse:(CBPeripheral *)peripheral {
    if (peripheral == self.band) [self drainWrites];
}

- (void)peripheral:(CBPeripheral *)peripheral didWriteValueForCharacteristic:(CBCharacteristic *)characteristic error:(NSError *)error {
    if (peripheral != self.band || characteristic != self.writeCharacteristic) return;
    self.writing = NO;
    if (error) [self disconnected:peripheral];
    else [self drainWrites];
}

- (void)peripheral:(CBPeripheral *)peripheral didUpdateValueForCharacteristic:(CBCharacteristic *)characteristic error:(NSError *)error {
    if (peripheral != self.band || characteristic != self.notifyCharacteristic) return;
    if (error) {
        [self disconnected:peripheral];
        return;
    }
    if (!characteristic.value.length) return;
    DeviceData_V8 *packet;
    @try {
        packet = [[BleSDK_V8 sharedManager] DataParsingWithData:characteristic.value];
    } @catch (NSException *exception) {
        // Never include vendor exception text or packet data in platform errors.
        if (self.workoutSink) {
            self.workoutSink(BYNDError(@"invalid_reply", @"Could not decode the workout packet."));
            [self stopWorkoutPulse];
        } else if (self.operation != BYNDBandIdle && self.operation != BYNDBandScan) {
            [self fail:@"invalid_reply" message:@"Could not decode the band packet."];
            [self detachBand];
        }
        return;
    }
    if (!packet || packet.dataType == DataError_V8) return;
    if (packet.dicData && ![packet.dicData isKindOfClass:NSDictionary.class]) {
        if (self.historyTypes) [self receiveHistory:packet];
        else if (self.operation == BYNDBandSetting && packet.dataType == self.settingReply) {
            [self fail:@"invalid_reply" message:@"Malformed setting."];
        }
        return;
    }
    [self receivePacket:packet];
}

#pragma mark - Identity and status

- (void)readIdentity {
    self.serial = nil;
    self.battery = nil;
    self.firmware = nil;
    self.statusReply = GetDeviceMacAddress_V8;
    [self after:self.operation == BYNDBandPPG ? 5 : 7 block:^{ [self rejectIdentity:@"identity_missing"]; }];
    [self send:[[BleSDK_V8 sharedManager] GetDeviceMacAddress]];
}

- (void)rejectIdentity:(NSString *)code {
    [self detachBand];
    [self fail:code message:@"Could not confirm the linked band's hardware identity."];
}

- (void)sendSetting {
    BleSDK_V8 *sdk = [BleSDK_V8 sharedManager];
    NSDictionary *v = self.settingValues;
    NSData *command = nil;
    if ([self.settingKind isEqual:@"profile"]) {
        MyPersonalInfo_V8 p = { [v[@"sex"] intValue], [v[@"age"] intValue], [v[@"height"] intValue],
                                [v[@"weight"] intValue], [v[@"stride"] intValue] };
        self.settingReply = v ? SetPersonalInfo_V8 : GetPersonalInfo_V8;
        if (!v) command = [sdk GetPersonalInfo];
        else if (v[@"sex"] && p.gender >= 0 && p.gender <= 1 && p.age >= 1 && p.age <= 120 &&
                 p.height >= 80 && p.height <= 230 && p.weight >= 25 && p.weight <= 250 &&
                 p.stride >= 20 && p.stride <= 160) command = [sdk SetPersonalInfo:p];
    } else if ([self.settingKind isEqual:@"pressure"]) {
        int d = [v[@"dia"] intValue], s = [v[@"sys"] intValue];
        self.settingReply = v ? setBloodPressureCalibration_V8 : getBloodPressureCalibration_V8;
        if (!v) command = [sdk GetBloodPressureCalibrationValue];
        else if (d >= 30 && d <= 180 && s >= 50 && s <= 245 && s > d)
            command = [sdk BloodPressureCalibrationWithMinDiastolicBP:d-10 maxDiastolicBP:d+10
                                                       minSystolicBP:s-10 maxSystolicBP:s+10];
    } else {
        MyAutomaticMonitoring_V8 m = {0};
        m.dataType = [[self.settingKind substringFromIndex:4] intValue];
        m.mode = [v[@"mode"] intValue];
        m.intervalTime = [v[@"interval"] intValue];
        m.weeks = (MyWeeks_V8){YES, YES, YES, YES, YES, YES, YES};
        m.endTime_Hour = 23;
        m.endTime_Minutes = 59;
        self.settingReply = v ? SetAutomaticMonitoring_V8 : GetAutomaticMonitoring_V8;
        if (!v) command = [sdk GetAutomaticMonitoringWithDataType:m.dataType];
        else if (v[@"mode"] && (m.mode == 0 || m.mode == 2) && m.intervalTime >= 5 &&
                 m.intervalTime <= 60 && m.intervalTime % 5 == 0) command = [sdk SetAutomaticHRMonitoring:m];
    }
    if (!command) {
        [self fail:@"invalid_setting" message:@"Invalid band setting."];
        return;
    }
    [self after:8 block:^{
        [self detachBand];
        [self fail:@"setting_timeout" message:@"No configuration reply."];
    }];
    [self send:command];
}

- (void)receiveSetting:(DeviceData_V8 *)packet {
    if (packet.dataType != self.settingReply) return;
    if (self.settingValues) {
        self.settingValues = nil;
        [self sendSetting];
        return;
    }
    NSDictionary *v = packet.dicData;
    NSDictionary *keys;
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    if (packet.dataType == GetPersonalInfo_V8) {
        keys = @{@"sex":@"gender", @"age":@"age", @"height":@"height", @"weight":@"weight", @"stride":@"stride"};
    } else if (packet.dataType == getBloodPressureCalibration_V8) {
        keys = @{@"minDia":@"minDiastolicBP", @"maxDia":@"maxDiastolicBP",
                 @"minSys":@"minSystolicBP", @"maxSys":@"maxSystolicBP"};
    } else {
        if (BYNDNumber(v[@"dataType"]).intValue != [[self.settingKind substringFromIndex:4] intValue]) return;
        keys = @{@"mode":@"workMode", @"interval":@"intervalTime"};
        result[@"allDay"] = @(([v[@"startTime"] isEqual:@"00:00"] && [v[@"endTime"] isEqual:@"23:59"] &&
                             BYNDNumber(v[@"weeks"]).intValue == 127) ? 1 : 0);
    }
    for (NSString *name in keys) {
        NSNumber *number = BYNDNumber(v[keys[name]]);
        if (!number || number.doubleValue != number.intValue) {
            [self fail:@"invalid_reply" message:@"Malformed setting."];
            return;
        }
        result[name] = @(number.intValue);
    }
    [self complete:result];
}

- (void)receiveIdentityOrStatus:(DeviceData_V8 *)packet {
    if (packet.dataType != self.statusReply) return;
    NSDictionary *values = packet.dicData;
    switch (packet.dataType) {
        case GetDeviceMacAddress_V8: {
            self.serial = BYNDHardwareMAC(values[@"macAddress"]);
            if (!self.serial) {
                [self rejectIdentity:@"identity_missing"];
                return;
            }
            if (self.expectedSerial && ![BYNDIdentity(self.expectedSerial) isEqualToString:BYNDIdentity(self.serial)]) {
                [self rejectIdentity:@"identity_mismatch"];
                return;
            }
            self.statusReply = DataError_V8;
                if (self.operation != BYNDBandRestart) [self alignBandClock];
            switch (self.operation) {
                case BYNDBandConnect:
                case BYNDBandStatus: [self readBattery]; return;
                case BYNDBandSleep:
                case BYNDBandExercise:
                case BYNDBandSteps:
                case BYNDBandHistory: [self startHistory]; return;
                case BYNDBandPPG: [self startPPG]; return;
                case BYNDBandSpO2: [self startSpO2]; return;
                case BYNDBandSetting: [self sendSetting]; return;
                case BYNDBandRestart: {
                    [self after:8 block:^{
                        [self detachBand];
                        [self fail:@"operation_timeout" message:@"The band did not acknowledge the restart."];
                    }];
                    [self send:[[BleSDK_V8 sharedManager] MCUReset]];
                    return;
                }
                default: return;
            }
        }
        case GetDeviceBattery_V8: {
            NSNumber *battery = BYNDNumber(values[@"batteryLevel"]);
            if (battery && battery.doubleValue >= 0 && battery.doubleValue <= 100) self.battery = @(battery.integerValue);
            [self readFirmware];
            return;
        }
        case GetDeviceVersion_V8:
            self.firmware = BYNDText(values[@"deviceVersion"]);
            [self finishStatus];
            return;
        default: return;
    }
}

- (void)alignBandClock {
    if (self.clockSet) return;
    self.clockSet = YES;
    NSCalendar *calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = NSTimeZone.localTimeZone;
    NSCalendarUnit fields = NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay |
        NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond;
    NSDateComponents *date = [calendar components:fields fromDate:NSDate.date];
    MyDeviceTime_V8 time = {
        .year = (int)date.year, .month = (int)date.month, .day = (int)date.day,
        .hour = (int)date.hour, .minute = (int)date.minute, .second = (int)date.second,
    };
    [self send:[[BleSDK_V8 sharedManager] SetDeviceTime:time]];
}

- (void)readBattery {
    self.statusReply = GetDeviceBattery_V8;
    [self after:4 block:^{ [self readFirmware]; }];
    [self send:[[BleSDK_V8 sharedManager] GetDeviceBatteryLevel]];
}

- (void)readFirmware {
    self.statusReply = GetDeviceVersion_V8;
    [self after:4 block:^{ [self finishStatus]; }];
    [self send:[[BleSDK_V8 sharedManager] GetDeviceVersion]];
}

- (void)finishStatus {
    NSString *identifier = self.band.identifier.UUIDString;
    NSMutableDictionary *status = [@{
        @"deviceId": identifier, @"transportId": identifier,
        @"serialNumber": self.expectedSerial ?: self.serial, @"connected": @YES,
        @"manufacturer": @"BYND", @"modelCode": @"V5", @"modelName": @"Smart Band",
    } mutableCopy];
    if (self.battery) status[@"batteryPercent"] = self.battery;
    if (self.firmware) status[@"firmwareVersion"] = self.firmware;
    NSNumber *rssi = self.scanRows[identifier][@"rssi"];
    if (rssi) status[@"rssi"] = rssi;
    [self complete:status];
}

#pragma mark - Paginated history

- (void)startHistory {
    if (self.operation == BYNDBandHistory) {
        [self prepareCaptureStorage:NO];
        return;
    }
    [self beginHistoryRequests];
}

- (void)beginHistoryRequests {
    if (self.operation == BYNDBandSleep) {
        self.historyTypes = @[@(DetailSleepData_V8)];
    } else if (self.operation == BYNDBandExercise) {
        self.historyTypes = @[@(ActivityModeData_V8)];
        self.historyDeadline = [self now] + 15;
    } else if (self.operation == BYNDBandSteps) {
        self.historyTypes = @[@(TotalActivityData_V8), @(DetailActivityData_V8)];
        self.historyDeadline = [self now] + 30;
    } else {
        self.historyTypes = @[
            @(StaticHR_V8), @(DynamicHR_V8), @(HRVData_V8), @(AutomaticSpo2Data_V8),
            @(TemperatureData_V8),
        ];
    }
    self.history = [NSMutableDictionary dictionary];
    self.historyIndex = 0;
    self.completeHistory = YES;
    [self requestNextHistoryType];
}

- (void)requestNextHistoryType {
    if (self.historyIndex >= self.historyTypes.count || [self now] >= self.historyDeadline) {
        BOOL complete = self.completeHistory && self.historyIndex >= self.historyTypes.count;
        NSDictionary *result = @{@"historyComplete": @(complete), @"history": self.history};
        // A late page from a truncated transfer must not complete a retry.
        if (!complete) [self detachBand];
        [self complete:result];
        return;
    }
    self.historyPackets = 0;
    self.historyRows = [NSMutableArray array];
    [self sendHistoryMode:0];
}

- (void)sendHistoryMode:(int)mode {
    BleSDK_V8 *sdk = [BleSDK_V8 sharedManager];
    NSData *command;
    switch (self.historyTypes[self.historyIndex].integerValue) {
        case DetailSleepData_V8: command = [sdk GetDetailSleepDataWithMode:mode withStartDate:nil]; break;
        case StaticHR_V8: command = [sdk GetSingleHRDataWithMode:mode withStartDate:nil]; break;
        case DynamicHR_V8: command = [sdk GetContinuousHRDataWithMode:mode withStartDate:nil]; break;
        case HRVData_V8: command = [sdk GetHRVDataWithMode:mode withStartDate:nil]; break;
        case AutomaticSpo2Data_V8: command = [sdk GetAutomaticSpo2DataWithMode:mode withStartDate:nil]; break;
        case TemperatureData_V8: command = [sdk GetTemperatureDataWithMode:mode withStartDate:nil]; break;
        case TotalActivityData_V8: command = [sdk GetTotalActivityDataWithMode:mode withStartDate:nil]; break;
        case DetailActivityData_V8: command = [sdk GetDetailActivityDataWithMode:mode withStartDate:nil]; break;
        case ActivityModeData_V8: command = [sdk GetActivityModeDataWithMode:mode withStartDate:nil needMETS:NO]; break;
        default: [self finishHistoryType:NO]; return;
    }
    [self armHistoryTimeout];
    [self send:command];
}

- (void)armHistoryTimeout {
    NSTimeInterval remaining = self.historyDeadline - [self now];
    [self after:MAX(0.1, MIN(8, remaining)) block:^{ [self finishHistoryType:NO]; }];
}

- (NSString *)historyKey:(DATATYPE_V8)type {
    switch (type) {
        case DetailSleepData_V8: return @"sleep";
        case StaticHR_V8: return @"staticHeartRate";
        case DynamicHR_V8: return @"dynamicHeartRate";
        case HRVData_V8: return @"hrv";
        case AutomaticSpo2Data_V8: return @"bloodOxygen";
        case TemperatureData_V8: return @"temperature";
        case TotalActivityData_V8: return @"totalActivity";
        case DetailActivityData_V8: return @"detailActivity";
        case ActivityModeData_V8: return @"exercise";
        default: return nil;
    }
}

- (void)finishHistoryType:(BOOL)complete {
    if (complete) {
        DATATYPE_V8 type = self.historyTypes[self.historyIndex].integerValue;
        self.history[[self historyKey:type]] = [self.historyRows copy];
    } else {
        self.completeHistory = NO;
    }
    ++self.historyIndex;
    [self requestNextHistoryType];
}

- (void)receiveHistory:(DeviceData_V8 *)packet {
    if (self.historyIndex >= self.historyTypes.count || packet.dataType != self.historyTypes[self.historyIndex].integerValue) return;
    NSArray *rows = [self historyRowsFromPacket:packet];
    if (!rows || self.historyRows.count + rows.count > BYNDHistoryRecordLimit || [self now] >= self.historyDeadline) {
        [self finishHistoryType:NO];
        return;
    }
    [self.historyRows addObjectsFromArray:rows];
    if (packet.dataEnd) {
        [self finishHistoryType:YES];
    } else if (++self.historyPackets == BYNDHistoryPageSize) {
        self.historyPackets = 0;
        [self sendHistoryMode:2];
    } else {
        [self armHistoryTimeout];
    }
}

- (NSArray<NSDictionary *> *)historyRowsFromPacket:(DeviceData_V8 *)packet {
    NSString *arrayKey;
    NSDictionary<NSString *, NSString *> *fields;
    switch (packet.dataType) {
        case DetailSleepData_V8:
            arrayKey = @"arrayDetailSleepData";
            fields = @{@"date": @"startTime_SleepData", @"arraySleepQuality": @"arraySleepQuality", @"sleepUnitLength": @"sleepUnitLength"};
            break;
        case StaticHR_V8:
            arrayKey = @"arraySingleHR";
            fields = @{@"staticHR": @"singleHR"};
            break;
        case DynamicHR_V8:
            arrayKey = @"arrayContinuousHR";
            fields = @{@"arrayDynamicHR": @"arrayHR"};
            break;
        case HRVData_V8:
            arrayKey = @"arrayHrvData";
            fields = @{@"hrv": @"hrv", @"stress": @"stress", @"heartRate": @"heartRate", @"highBP": @"systolicBP", @"lowBP": @"diastolicBP"};
            break;
        case AutomaticSpo2Data_V8:
            arrayKey = @"arrayAutomaticSpo2Data";
            fields = @{@"Blood_oxygen": @"automaticSpo2Data"};
            break;
        case TemperatureData_V8:
            arrayKey = @"arrayemperatureData"; // Spelling used by the vendor parser.
            fields = @{@"temperature": @"temperature"};
            break;
        case TotalActivityData_V8:
            arrayKey = @"arrayTotalActivityData";
            fields = @{@"step": @"step", @"calories": @"calories", @"distance": @"distance"};
            break;
        case DetailActivityData_V8:
            arrayKey = @"arrayDetailActivityData";
            fields = @{@"step": @"step"};
            break;
        case ActivityModeData_V8:
            arrayKey = @"arrayActivityModeData";
            fields = @{@"sportModel": @"activityMode", @"ExerciseTime": @"activeMinutes",
                       @"heartRate": @"heartRate", @"distance": @"distance",
                       @"step": @"step", @"calories": @"calories"};
            break;
        default: return @[];
    }
    if (packet.dicData && ![packet.dicData isKindOfClass:NSDictionary.class]) return nil;
    id raw = packet.dicData[arrayKey];
    // V8 returns arrayemperatureData, while the newer header documents arrayTemperatureData.
    if (packet.dataType == TemperatureData_V8 && ![raw isKindOfClass:NSArray.class]) {
        raw = packet.dicData[@"arrayTemperatureData"];
    }
    // A standalone end marker can have no payload. Unknown nonempty payloads
    // must never acknowledge an empty, successful history.
    if (!raw && packet.dataEnd && !packet.dicData.count) return @[];
    if (![raw isKindOfClass:NSArray.class]) return nil;
    NSMutableArray *records = [NSMutableArray array];
    for (id entry in raw) {
        if (![entry isKindOfClass:NSDictionary.class]) return nil;
        NSDictionary *row = entry;
        NSString *date = BYNDText(row[fields[@"date"] ?: @"date"]);
        if (!date) return nil;
        if (packet.dataType == HRVData_V8 && [self isCaptureHistoryDate:date]) continue;
        NSMutableDictionary *record = [@{@"date": date} mutableCopy];
        [fields enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *source, BOOL *stop) {
            id value = row[source];
            if ([key isEqual:@"date"]) return;
            if ([key isEqual:@"arraySleepQuality"] || [key isEqual:@"arrayDynamicHR"]) {
                if (![value isKindOfClass:NSArray.class] || ![value count]) return;
                NSMutableArray *samples = [NSMutableArray array];
                for (id sample in value) {
                    NSNumber *number = BYNDNumber(sample);
                    if (!number && packet.dataType == DetailSleepData_V8) return;
                    [samples addObject:number ?: @0];
                }
                record[key] = samples;
            } else {
                NSNumber *number = BYNDNumber(value);
                if (number) record[key] = number;
            }
        }];
        if (packet.dataType == DetailSleepData_V8 && !record[@"arraySleepQuality"]) return nil;
        if (record.count <= 1) return nil;
        [records addObject:record];
    }
    return records;
}

#pragma mark - Measurement history isolation

// Only immutable inputs cross queues. Serialize access even across engine
// replacement so a read cannot observe an older, still-pending capture write.
- (void)prepareCaptureStorage:(BOOL)record {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        queue = dispatch_queue_create("com.bynd.band.capture-storage", DISPATCH_QUEUE_SERIAL);
    });
    NSString *serial = self.serial;
    NSInteger seconds = self.captureSeconds;
    NSUInteger generation = self.generation;
    [self after:5 block:^{
        [self fail:@"history_storage_unavailable" message:@"Band history storage timed out."];
    }];
    dispatch_async(queue, ^{
        NSURL *url = [BYNDBandPlugin captureWindowsURLForSerial:serial];
        NSArray *windows = [BYNDBandPlugin readCaptureWindowsAtURL:url];
        BOOL valid = windows != nil && (!record || [BYNDBandPlugin recordCaptureWindowAtURL:url
                                                                         windows:windows seconds:seconds]);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (generation != self.generation) return;
            if (!valid) {
                [self fail:@"history_storage_unavailable" message:@"Could not verify band history storage."];
            } else if (record) {
                [self beginPPG];
            } else {
                self.ppgWindows = windows;
                [self beginHistoryRequests];
            }
        });
    });
}

+ (NSURL *)captureWindowsURLForSerial:(NSString *)serial {
    if (!BYNDHardwareMAC(serial)) return nil;
    NSFileManager *files = NSFileManager.defaultManager;
    NSURL *support = [[files URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask] firstObject];
    NSURL *directory = [support URLByAppendingPathComponent:@"BandCaptures" isDirectory:YES];
    if (!directory || ![files createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:NULL]) return nil;
    [directory setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:NULL];
    return [directory URLByAppendingPathComponent:BYNDIdentity(serial) isDirectory:NO];
}

+ (NSArray<NSArray<NSString *> *> *)readCaptureWindowsAtURL:(NSURL *)url {
    if (!url) return nil;
    NSError *error = nil;
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:&error];
    if (!data) {
        return ([error.domain isEqualToString:NSCocoaErrorDomain] &&
                (error.code == NSFileReadNoSuchFileError || error.code == NSFileNoSuchFileError)) ? @[] : nil;
    }
    id values = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![values isKindOfClass:NSArray.class]) return nil;
    for (id window in values) {
        if (![window isKindOfClass:NSArray.class] || [window count] != 2 ||
            !BYNDText(window[0]) || !BYNDText(window[1])) return nil;
    }
    return values;
}

+ (BOOL)recordCaptureWindowAtURL:(NSURL *)url windows:(NSArray *)windows seconds:(NSInteger)seconds {
    if (!url || !windows) return NO;
    NSDate *now = NSDate.date;
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = NSTimeZone.localTimeZone;
    formatter.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    NSString *first = [formatter stringFromDate:[now dateByAddingTimeInterval:-BYNDCaptureClockTolerance]];
    NSString *last = [formatter stringFromDate:[now dateByAddingTimeInterval:45 + seconds + BYNDCaptureClockTolerance]];
    NSMutableArray *merged = [NSMutableArray array];
    for (NSArray<NSString *> *window in windows) {
        if ([window[1] compare:first] == NSOrderedAscending || [window[0] compare:last] == NSOrderedDescending) {
            [merged addObject:window];
        } else {
            if ([window[0] compare:first] == NSOrderedAscending) first = window[0];
            if ([window[1] compare:last] == NSOrderedDescending) last = window[1];
        }
    }
    [merged addObject:@[first, last]];
    NSData *data = [NSJSONSerialization dataWithJSONObject:merged options:0 error:NULL];
    return [data writeToURL:url options:NSDataWritingAtomic | NSDataWritingFileProtectionCompleteUntilFirstUserAuthentication error:NULL];
}

- (BOOL)isCaptureHistoryDate:(NSString *)date {
    NSString *wallTime = BYNDWallTime(date);
    for (NSArray<NSString *> *window in self.ppgWindows) {
        if ([wallTime compare:window[0]] != NSOrderedAscending && [wallTime compare:window[1]] != NSOrderedDescending) return YES;
    }
    return NO;
}

#pragma mark - PPG and on-demand SpO2

- (void)receivePacket:(DeviceData_V8 *)packet {
    if (self.workoutSink && (packet.dataType == RealTimeStep_V8 || packet.dataType == DeviceMeasurement_HR_V8)) {
        NSNumber *bpm = BYNDNumber(packet.dicData[@"heartRate"]);
        if (bpm.doubleValue >= 20 && bpm.doubleValue <= 250 && bpm.doubleValue == bpm.intValue) {
            self.workoutSink(@{@"bpm": @(bpm.intValue), @"at": @(llround(NSDate.date.timeIntervalSince1970 * 1000))});
        }
        return;
    }
    if (self.statusReply != DataError_V8 && self.operation != BYNDBandIdle && self.operation != BYNDBandScan) {
        [self receiveIdentityOrStatus:packet];
        return;
    }
    switch (self.operation) {
        case BYNDBandSleep:
        case BYNDBandExercise:
        case BYNDBandSteps:
        case BYNDBandHistory: [self receiveHistory:packet]; return;
        case BYNDBandSetting: [self receiveSetting:packet]; return;
        case BYNDBandPPG: if (self.captureTimer) [self receivePPG:packet]; return;
        case BYNDBandSpO2: if (self.captureRequested > 0) [self receiveSpO2:packet]; return;
        case BYNDBandRestart:
            if (packet.dataType == MCUReset_V8) {
                [self complete:nil];
                [self detachBand];
            }
            return;
        default: return;
    }
}

- (void)startPPG {
    if (!self.heartSink) {
        [self fail:@"capture_failed" message:@"The pulse waveform listener is unavailable."];
        return;
    }
    [self prepareCaptureStorage:YES];
}

- (void)beginPPG {
    [self.timeout invalidate];
    self.timeout = nil;
    self.captureRequested = [self now];
    self.firstWave = 0;
    self.lastWave = 0;
    self.sampleCount = 0;
    self.lastPacketID = -1;
    self.packetsReceived = 0;
    self.packetsLost = 0;
    self.startRetries = 0;
    self.explicitPPG = NO;
    self.waveformType = DataError_V8;
    self.captureTimer = [NSTimer scheduledTimerWithTimeInterval:0.25 repeats:YES block:^(NSTimer *timer) { [self checkPPG]; }];
    [self startWaveStream];
    FlutterResult started = self.callback;
    self.callback = nil;
    started(nil);
    [self heart:@{@"event": @"ecg_started", @"durationSeconds": @(self.captureSeconds)}];
}

- (void)startWaveStream {
    BleSDK_V8 *sdk = [BleSDK_V8 sharedManager];
    if (self.explicitPPG) {
        [self send:[sdk ppgWithMode:1 ppgStatus:0]];
    } else {
        // The vendor iOS PPG demo opens HRV and enables streaming on its ACK.
        [self send:[sdk manualMeasurementWithDataType:hrvData_v8 measurementTime:(int)self.captureSeconds open:YES]];
        [self send:[sdk setECGRealtimeDuringHRVEnabled:YES]];
    }
}

- (void)checkPPG {
    NSTimeInterval now = [self now];
    if (self.firstWave == 0) {
        NSTimeInterval waiting = now - self.captureRequested;
        if (waiting > 42) {
            [self finishPPG:@"ecg_failed" code:@"no_waveform"];
        } else if (self.startRetries < 12 && waiting >= (self.startRetries + 1) * 3) {
            ++self.startRetries;
            if (self.startRetries == 10) {
                [self stopWaveStream];
                self.explicitPPG = YES;
            }
            [self startWaveStream];
            [self heart:@{@"event": @"ecg_retry", @"retry": @(self.startRetries)}];
        }
        return;
    }
    NSTimeInterval minimum = self.captureSeconds - 1;
    if (self.lastWave - self.firstWave >= minimum && now - self.firstWave >= self.captureSeconds) {
        BOOL enough = self.sampleCount >= 250 && self.packetsLost <= MAX(2, self.packetsReceived / 10);
        [self finishPPG:enough ? @"ecg_completed" : @"ecg_failed" code:enough ? nil : @"weak_signal"];
    } else if (now - self.lastWave > 3 || now - self.firstWave > self.captureSeconds + 4) {
        [self finishPPG:@"ecg_failed" code:@"weak_signal"];
    }
}

- (void)receivePPG:(DeviceData_V8 *)packet {
    if (packet.dataType == DeviceMeasurement_V8 && !self.explicitPPG && self.firstWave == 0) {
        [self send:[[BleSDK_V8 sharedManager] setECGRealtimeDuringHRVEnabled:YES]];
        return;
    }
    if (packet.dataType == ECG_Failed_V8 && self.firstWave > 0) {
        [self finishPPG:@"ecg_failed" code:@"weak_signal"];
        return;
    }
    NSDictionary *values = packet.dicData;
    if (packet.dataType == ECG_Success_Result_V8 || packet.dataType == ppgResult_V8 || packet.dataType == DeviceMeasurement_HRV_V8) {
        if (self.firstWave == 0) return;
        NSNumber *heartRate = BYNDNumber(values[@"heartRate"] ?: values[@"HeartRate"]);
        NSNumber *hrv = BYNDNumber(values[@"hrv"] ?: values[@"HRV"]);
        NSMutableDictionary *metrics = [@{@"event": @"ecg_metrics"} mutableCopy];
        if (heartRate) metrics[@"heartRate"] = heartRate;
        if (hrv) metrics[@"hrv"] = hrv;
        if (metrics.count > 1) [self heart:metrics];
        return;
    }
    id raw;
    if (packet.dataType == realtimePPGData_V8) raw = values[@"arrayPPGData"];
    else if (packet.dataType == ECG_RawData_V8 && !self.explicitPPG) raw = values[@"arrayEcgRawData"];
    else return;
    if (self.waveformType != DataError_V8 && self.waveformType != packet.dataType) return;
    if (![raw isKindOfClass:NSArray.class] || [raw count] == 0) return;
    NSMutableArray *samples = [NSMutableArray array];
    for (id entry in raw) {
        NSNumber *sample = BYNDNumber(entry);
        if (!sample || sample.doubleValue < INT32_MIN || sample.doubleValue > INT32_MAX) return;
        [samples addObject:@(sample.intValue)];
    }
    NSNumber *packetID = BYNDNumber(values[@"packetID"]);
    if (packetID) {
        NSInteger identifier = packetID.integerValue & 255;
        if (self.lastPacketID >= 0) {
            NSInteger delta = (identifier - self.lastPacketID + 256) & 255;
            if (delta == 0 || delta > 128) return;
            self.packetsLost += delta - 1;
        }
        self.lastPacketID = identifier;
    }
    NSTimeInterval now = [self now];
    if (self.lastWave > 0 && now - self.lastWave > 3) {
        [self finishPPG:@"ecg_failed" code:@"weak_signal"];
        return;
    }
    if (self.firstWave == 0) {
        self.firstWave = now;
        self.waveformType = packet.dataType;
    }
    self.lastWave = now;
    self.sampleCount += samples.count;
    ++self.packetsReceived;
    // The generic HRV-waveform packet does not identify the physical sensor
    // on every V8 firmware. Only the dedicated optical packet confirms PPG.
    NSString *kind = packet.dataType == realtimePPGData_V8 ? @"ppg" : @"unknown";
    [self heart:@{@"event": @"ecg_waveform", @"waveformKind": kind, @"samples": samples}];
}

- (void)heart:(NSDictionary *)event {
    if (self.heartSink) self.heartSink(event);
}

- (void)stopWaveStream {
    BleSDK_V8 *sdk = [BleSDK_V8 sharedManager];
    if (self.explicitPPG) {
        [self send:[sdk ppgWithMode:3 ppgStatus:0]];
        [self send:[sdk ppgWithMode:5 ppgStatus:0]];
    } else {
        [self send:[sdk setECGRealtimeDuringHRVEnabled:NO]];
        [self send:[sdk manualMeasurementWithDataType:hrvData_v8 measurementTime:(int)self.captureSeconds open:NO]];
    }
}

- (void)finishPPG:(NSString *)event code:(NSString *)code {
    [self.captureTimer invalidate];
    self.captureTimer = nil;
    [self stopWaveStream];
    self.captureRequested = 0;
    long long duration = llround((self.lastWave - self.firstWave) * 1000);
    [self complete:nil];
    [self heart:code ? @{@"event": event, @"code": code} : @{@"event": event, @"durationMillis": @(duration)}];
}

- (void)cancelPPG {
    if (self.operation != BYNDBandPPG) return;
    if (self.captureTimer) {
        [self finishPPG:@"ecg_cancelled" code:@"cancelled"];
    } else {
        [self detachBand];
        [self fail:@"cancelled" message:@"The PPG capture was cancelled."];
    }
}

- (void)startSpO2 {
    self.captureRequested = [self now];
    self.spo2Readings = 0;
    self.lastSpo2 = nil;
    self.lastSpo2HeartRate = nil;
    BleSDK_V8 *sdk = [BleSDK_V8 sharedManager];
    [self after:45 block:^{ [self fail:@"weak_signal" message:@"The band did not report an SpO2 measurement."]; }];
    [self send:[sdk RealTimeDataWithType:1]];
    [self send:[sdk manualMeasurementWithDataType:spo2Data_V8 measurementTime:30 open:YES]];
}

- (void)receiveSpO2:(DeviceData_V8 *)packet {
    if (packet.dataType != RealTimeStep_V8 && packet.dataType != DeviceMeasurement_Spo2_V8) return;
    NSTimeInterval elapsed = [self now] - self.captureRequested;
    if (elapsed < 6) return;
    NSDictionary *values = packet.dicData;
    NSNumber *spo2 = BYNDNumber(values[@"spo2"] ?: values[@"Spo2"]);
    if (!spo2 || spo2.doubleValue < 50 || spo2.doubleValue > 100) return;
    self.lastSpo2 = spo2;
    self.lastSpo2HeartRate = BYNDNumber(values[@"heartRate"]);
    ++self.spo2Readings;
    if (packet.dataType != DeviceMeasurement_Spo2_V8 && (self.spo2Readings < 3 || elapsed < 12)) return;
    NSISO8601DateFormatter *formatter = [[NSISO8601DateFormatter alloc] init];
    NSMutableDictionary *reading = [@{@"spo2": self.lastSpo2, @"measuredAt": [formatter stringFromDate:NSDate.date]} mutableCopy];
    if (self.lastSpo2HeartRate.doubleValue >= 20 && self.lastSpo2HeartRate.doubleValue <= 250) reading[@"heartRate"] = self.lastSpo2HeartRate;
    [self stopSpO2];
    [self complete:reading];
}

- (void)stopSpO2 {
    BleSDK_V8 *sdk = [BleSDK_V8 sharedManager];
    [self send:[sdk manualMeasurementWithDataType:spo2Data_V8 measurementTime:30 open:NO]];
    [self send:[sdk RealTimeDataWithType:0]];
    self.captureRequested = 0;
}

@end
#endif
