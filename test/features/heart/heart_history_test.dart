import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/auth/auth_session.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'package:new_jcvital/features/heart/application/heart_history_sync.dart';
import 'package:new_jcvital/features/heart/domain/heart_rate_sample_upload.dart';
import 'package:new_jcvital/features/heart/domain/heart_vital_history.dart';
import '../../support/auth_fakes.dart' show MemoryAccessStorage;
import 'heart_test_support.dart';

void main() {
  test('invalid band dates and clocks cannot roll into another day', () {
    final samples = heartRateSamplesFromHistory({
      'staticHeartRate': [
        {'date': '2025.02.29 10:00:00', 'staticHR': 70},
        {'date': '2026-11-13T24:30:00Z', 'staticHR': 71},
        {'date': '2026.11.13 23:60:00', 'staticHR': 72},
        {'date': '2024-02-29T23:59:59.125-03:00', 'staticHR': 73},
      ],
    });
    expect(samples.map((s) => s.bpm), [73]);
    expect(samples.single.measuredAt, DateTime.utc(2024, 3, 1, 2, 59, 59, 125));
  });

  test(
    'invalid calendar dates never create daily totals or oxygen readings',
    () {
      final rows = heartVitalsFromHistory({
        'totalActivity': [
          {'date': '2026.04.31', 'steps': 1700},
        ],
        'bloodOxygen': [
          {'date': '2026-11-13T12:59:60Z', 'Blood_oxygen': 98},
        ],
      });
      expect(rows, isEmpty);
    },
  );

  test('HRV accepts SDK aliases and skips zero and repeated samples', () {
    final rows = heartVitalsFromHistory({
      'hrv': [
        {'date': '2026-11-14T01:00:00.000Z', 'hrvValue': '46', 'stress': 20},
        {'date': '2026.11.14 01:00:00Z', 'hrv': 46},
        {'date': '2026.11.14 01:30:00Z', 'hrv': 0},
      ],
    });
    expect(rows.values.single.map((r) => r['value']), [46, 20]);
  });
  test('oxygen uses local day and deduplicates timestamp formats', () {
    final instant = DateTime.utc(2026, 11, 13, 23, 59);
    final day = instant.toLocal().toIso8601String().split('T').first;
    final rows = heartVitalsFromHistory({
      'bloodOxygen': [
        {'date': instant.toIso8601String(), 'automaticSpo2Data': 98},
        {'date': '2026.11.13 23:59:00Z', 'Blood_oxygen': '98'},
        {'date': '2026.11.13 23:55:00Z', 'Blood_oxygen': 0},
      ],
    });
    expect(rows[day]!.single['value'], 98);
    expect(rows[day]!.single['measuredAt'], instant.toIso8601String());
  });
  test('temperature preserves subsecond precision across local dates', () {
    final stamp = DateTime.utc(2025, 1, 1, 23, 59, 40, 456);
    final rows = heartVitalsFromHistory({
      'temperature': [
        {'date': stamp.toIso8601String(), 'temperature': 34.5},
      ],
    });
    expect(
      rows.keys.single,
      stamp.toLocal().toIso8601String().split('T').first,
    );
    expect(rows.values.single.single['measuredAt'], stamp.toIso8601String());
  });
  test('iOS daily steps are cumulative, including zero and later totals', () {
    final records = heartVitalsFromHistory({
      'totalActivity': [
        {'date': '2026.11.13', 'steps': 0},
        {'date': '2026.11.14', 'steps': 2400},
        {'date': '2026.11.14', 'step': 2700},
        {'date': '2026.11.14', 'steps': 'NaN'},
      ],
    });
    expect(records['2026-11-13']!.single['value'], 0);
    expect(records['2026-11-14'], [
      {
        'metricType': 'steps',
        'valueType': 'aggregate',
        'statDate': '2026-11-14',
        'clientReadingId': 'steps:2026-11-14:2700',
        'context': 'cumulative',
        'unit': 'count',
        'value': 2700,
      },
    ]);
  });
  test('timestamped band stress readings become daily vital samples', () {
    final grouped = heartVitalsFromHistory({
      'metrics': {'stress': 48},
      'hrv': [
        {'date': '2026.11.13 22:00:00', 'hrv': '52', 'stress': '37'},
        {'date': '2026.11.14 08:00:00', 'hrv': '58', 'stress': 0},
      ],
    });
    expect(grouped.keys, ['2026-11-13', '2026-11-14']);
    final stress = grouped['2026-11-13']!.firstWhere(
      (r) => r['metricType'] == 'stress',
    );
    expect(stress['metricType'], 'stress');
    expect(stress['value'], 37);
    expect(stress['statDate'], '2026-11-13');
    expect(stress['clientReadingId'], startsWith('stress@'));
    expect(
      grouped['2026-11-14']!.where((r) => r['metricType'] == 'stress'),
      isEmpty,
    );
  });
  test(
    'invalid sensor slots leave timestamp gaps; duplicate histories remain idempotent',
    () {
      final row = {
        'date': '2026.11.14 10:00:00',
        'arrayDynamicHR': '[60, bad, 0, 64, 255]',
      };
      final points = heartRateSamplesFromHistory({
        'dynamicHeartRate': [row, row],
        'staticHeartRate': [
          {'date': '2026.11.14 10:00:00', 'staticHR': '72'},
        ],
      });
      expect(points.length, 3);
      expect(points.where((p) => p.context == 'continuous').map((p) => p.bpm), [
        60,
        64,
      ]);
      expect(
        points.last.measuredAt.difference(points.first.measuredAt).inSeconds,
        30,
      );
      expect(points.where((p) => p.context == 'manual').single.bpm, 72);
    },
  );
  test(
    'HRV, blood pressure and oxygen require their own timestamps and valid values',
    () {
      final grouped = heartVitalsFromHistory({
        'metrics': {'hrv': 70, 'bloodOxygen': 98},
        'hrv': [
          {
            'date': '2026.11.13 22:00:00',
            'hrv': '50',
            'highBP': '120',
            'lowBP': '78',
          },
          {
            'date': '2026.11.13 22:00:00',
            'hrv': '50',
            'highBP': '120',
            'lowBP': '78',
          },
          {'date': 'invalid', 'hrv': 66},
          {'date': '2026.11.14 10:00:00', 'hrv': -1, 'highBP': 70, 'lowBP': 90},
        ],
        'bloodOxygen': [
          {'date': '2026.11.13 22:00:00', 'Blood_oxygen': '98'},
          {'date': '2026.11.14 10:00:00', 'Blood_oxygen': 101},
        ],
        'temperature': [
          {'date': '2026.11.13 22:00:00', 'temperature': '33.6'},
          {'date': '2026.11.13 22:00:00', 'temperature': '50.0'},
        ],
      });
      expect(grouped.keys, ['2026-11-13']);
      expect(grouped.values.single.length, 4);
      expect(grouped.values.single.map((r) => r['metricType']), [
        'blood_pressure',
        'hrv',
        'skin_temperature',
        'spo2',
      ]);
      final skin = grouped.values.single.firstWhere(
        (r) => r['metricType'] == 'skin_temperature',
      );
      expect(skin['value'], 33.6);
      expect(skin['unit'], 'celsius');
    },
  );
  for (final count in [0, 1, 49, 50, 51, 100, 1000, 10000]) {
    test('heart history: $count readings survive overlap and reordering', () {
      final start = DateTime(2025, 1, 1, 23, 59, 50);
      final rows = [
        for (var i = 0; i < count; i++)
          <String, dynamic>{
            'date': start.add(Duration(seconds: i * 10)).toIso8601String(),
            'staticHR': 70,
          },
      ];
      final actual = heartRateSamplesFromHistory({
        'staticHeartRate': [...rows.reversed, ...rows],
      });
      expect(actual, hasLength(count));
      for (var i = 0; i < count; i++) {
        expect(
          actual[i].measuredAt,
          start.add(Duration(seconds: i * 10)).toUtc(),
        );
      }
    });
  }

  test(
    'sync chunks heart samples and submits deterministic complete-day vital batches',
    () async {
      final session = AuthSession(storage: MemoryAccessStorage());
      await session.setAccessToken('a');
      final gateway = FakeHeartGateway()
        ..history = {
          'historyComplete': true,
          'history': {
            'dynamicHeartRate': [
              {
                'date': '2026.11.13 23:59:50',
                'arrayDynamicHR': [150],
              },
              {
                'date': '2026.11.14 00:00:00',
                'arrayDynamicHR': List.filled(501, 60),
              },
              {
                'date': '2099.01.01 00:00:00',
                'arrayDynamicHR': [80],
              },
            ],
            'hrv': [
              {
                'date': '2026.11.14 00:00:00',
                'hrv': 55,
                'highBP': 120,
                'lowBP': 80,
              },
            ],
            'bloodOxygen': [
              {'date': '2026.11.13 23:59:59', 'Blood_oxygen': 92},
              {'date': '2026.11.14 00:00:00', 'Blood_oxygen': 98},
            ],
          },
        };
      final requests = <http.Request>[];
      final client = ApiClient(
        baseUrl: Uri.parse('https://example.test/api/v1'),
        tokenProvider: () async => 'a',
        client: MockClient((r) async {
          requests.add(r);
          final body = jsonDecode(r.body);
          return http.Response(
            jsonEncode({
              'code': 200,
              'data': r.url.path.endsWith('/samples')
                  ? {'accepted': (body['samples'] as List).length}
                  : {
                      'acceptedCount': (body['records'] as List).length,
                      'rejectedCount': 0,
                    },
            }),
            200,
          );
        }),
      );
      final sync = HeartHistorySync(client, gateway, session: session);
      final device = DeviceSnapshot(
        boundAt: DateTime(2026, 11, 14),
        id: 'cloud-id',
        serialNumber: 'B1',
        connected: true,
        transportId: 'ble',
      );
      expect(await sync.sync(device), 501);
      expect((jsonDecode(requests[0].body)['samples'] as List).length, 500);
      expect((jsonDecode(requests[1].body)['samples'] as List).length, 1);
      final vital = jsonDecode(requests[2].body);
      expect((vital['records'] as List).length, 2);
      expect(
        (vital['records'] as List).any(
          (r) => r['metricType'] == 'blood_pressure',
        ),
        isFalse,
      );
      expect(vital['deviceId'], 'cloud-id');
      await sync.sync(device);
      expect(
        jsonDecode(requests[5].body)['clientBatchId'],
        vital['clientBatchId'],
      );
      gateway.history['historyComplete'] = false;
      await expectLater(
        sync.sync(device),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'partial_sync'),
        ),
      );
      expect(requests, hasLength(9));
      gateway.history = {
        'historyComplete': true,
        'history': {
          'bloodOxygen': [
            for (var i = 0; i < 5001; i++)
              {
                'date': DateTime(2026, 11, 14, 8, 0, i).toIso8601String(),
                'Blood_oxygen': 98,
              },
          ],
        },
      };
      await sync.sync(device);
      final pages = requests.skip(9).map((r) => jsonDecode(r.body)).toList();
      expect(pages.map((p) => p['records'].length), [
        1000,
        1000,
        1000,
        1000,
        1000,
        1,
      ]);
      expect(pages.map((p) => p['clientBatchId']).toSet(), hasLength(6));
      client.close();
      gateway.dispose();
      await session.signOut();
      session.dispose();
    },
  );
}
