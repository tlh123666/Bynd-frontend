import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_preparation_heart_rate.dart';

void main() {
  testWidgets('准备页只显示当前手环最近同步的读数，重建不重复请求，到期清空', (tester) async {
    var requests = 0;
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((request) async {
        requests++;
        expect(request.url.path, '/api/v1/me/heart-rate/latest');
        return http.Response(
          jsonEncode({
            'code': 200,
            'data': {
              'sample': {
                'bpm': 73,
                'context': 'continuous',
                'deviceSerial': 'a',
                'measuredAt': DateTime.now()
                    .toUtc()
                    .subtract(const Duration(minutes: 4))
                    .toIso8601String(),
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    Future<void> show(String? serial) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ActivityPreparationHeartRate(
              deviceSerial: serial,
              client: client,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(null);
    expect(requests, 0);
    await show('b');
    expect(find.text('73'), findsNothing);
    await show('a');
    await show('a');
    expect(requests, 2);
    expect(find.text('73'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    expect(find.text('73'), findsNothing);
    await show(null);
    expect(requests, 2);
  });
}
