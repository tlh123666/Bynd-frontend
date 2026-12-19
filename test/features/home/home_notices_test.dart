import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'package:new_jcvital/features/home/data/home_band_activity.dart';
import 'package:new_jcvital/features/travel/data/travel_plan.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  test(
    'exercise cards require a complete, finished band record from today',
    () {
      final device = DeviceSnapshot(
        boundAt: DateTime(2026, 12, 6, 16),
        id: 'device-1',
        serialNumber: 'BAND1',
      );
      final now = DateTime(2026, 12, 6, 17);
      const row = {
        'date': '2026.12.06 16:00:00',
        'sportModel': '0',
        'ExerciseTime': '1800',
        'heartRate': 142,
        'distance': '5,20',
      };
      expect(
        HomeBandActivity.fromBand(
          row,
          device.copyWith(boundAt: DateTime(2026, 12, 6, 16, 1)),
          now,
        ),
        isNull,
      );
      final workout = HomeBandActivity.fromBand(row, device, now)!;
      expect(workout.activityId, 'corrida');
      expect(workout.ended, DateTime(2026, 12, 6, 16, 30));
      expect(workout.bpm, 142);
      expect(workout.distance, 5200);
      expect(workout.id, HomeBandActivity.fromBand(row, device, now)!.id);
      expect(
        HomeBandActivity.fromBand({...row, 'ExerciseTime': 0}, device, now),
        isNull,
      );
      expect(
        HomeBandActivity.fromBand({...row, 'sportModel': 6}, device, now),
        isNull,
      );
      expect(
        HomeBandActivity.fromBand(row, device, DateTime(2026, 12, 6, 16, 15)),
        isNull,
      );
      expect(
        HomeBandActivity.fromBand(row, device, DateTime(2026, 12, 7)),
        isNull,
      );
    },
  );

  test('trips use the departure airport calendar and end after returning', () {
    data.initializeTimeZones();
    final trip = TravelPlan(
      from: TravelAirport(
        'GRU',
        'São Paulo',
        'Brazil',
        tz.getLocation('America/Sao_Paulo'),
      ),
      to: TravelAirport(
        'LIS',
        'Lisboa',
        'Portugal',
        tz.getLocation('Europe/Lisbon'),
      ),
      departure: DateTime(2026, 12, 9, 19),
      arrival: DateTime(2026, 12, 10, 8),
      returnDeparture: DateTime(2026, 12, 15, 14),
      returnArrival: DateTime(2026, 12, 15, 22),
    );
    expect(trip.homeNoticeDays(DateTime.utc(2026, 12, 6, 2)), isNull);
    expect(trip.homeNoticeDays(DateTime.utc(2026, 12, 6, 4)), 3);
    expect(trip.homeNoticeDays(DateTime.utc(2026, 12, 11)), 0);
    expect(trip.homeNoticeDays(DateTime.utc(2026, 12, 16, 2)), isNull);
  });
}
