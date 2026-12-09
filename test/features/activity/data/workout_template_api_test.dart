import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/workout_template_api.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../exercise_catalog_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    installExerciseCatalogTestItems();
    SharedPreferences.setMockInitialValues({});
    AuthTokenStore.instance.setAccessToken('template-token');
  });

  tearDown(() => AuthTokenStore.instance.clear());

  test(
    'user templates are fetched in cursor pages and list merges them',
    () async {
      final exercise = (await ExerciseCatalogItem.load()).first;
      final requests = <Uri>[];
      final api = WorkoutTemplateApi(
        client: ApiClient(
          baseUrl: Uri.parse('http://localhost/api/v1'),
          tokenProvider: () async => 'template-token',
          client: MockClient((request) async {
            requests.add(request.url);
            final secondPage =
                request.url.queryParameters['cursor'] == 'cursor-1';
            return http.Response(
              jsonEncode({
                'code': 0,
                'data': {
                  'pageSize': 1,
                  'nextCursor': secondPage ? null : 'cursor-1',
                  'items': [
                    {
                      'id': secondPage ? 'template-2' : 'template-1',
                      'clientRequestId': secondPage ? 'client-2' : 'client-1',
                      'name': secondPage ? 'Second' : 'First',
                      'exercises': [
                        {
                          'id': exercise.id,
                          'sets': [
                            {'amount': 8, 'weight': 20},
                          ],
                        },
                      ],
                      'createdAt': '2026-12-09T00:00:00Z',
                      'updatedAt': '2026-12-09T00:00:00Z',
                    },
                  ],
                },
              }),
              200,
            );
          }),
        ),
      );

      final templates = await api.list();

      expect(templates.map((item) => item.name), ['First', 'Second']);
      expect(requests, hasLength(2));
      expect(requests.first.queryParameters['pageSize'], '20');
      expect(requests.first.queryParameters, isNot(contains('cursor')));
      expect(requests.last.queryParameters['cursor'], 'cursor-1');
    },
  );
}
