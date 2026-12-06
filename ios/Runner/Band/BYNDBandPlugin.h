#import <Flutter/Flutter.h>

NS_ASSUME_NONNULL_BEGIN

@interface BYNDBandPlugin : NSObject
- (instancetype)initWithMessenger:(NSObject<FlutterBinaryMessenger> *)messenger
    NS_SWIFT_NAME(init(messenger:));
@end

NS_ASSUME_NONNULL_END
