import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/features/activity/data/activity_map_http_client.dart';

void main() {
  final url = Uri.parse('https://example.test/tile');

  test(
    'tile download preserves response bytes and identifying headers',
    () async {
      final inner = MockClient((request) async {
        expect(request.headers['User-Agent'], 'BYND');
        return http.Response.bytes(
          [1, 2, 3],
          200,
          headers: {'content-type': 'image/png'},
        );
      });
      final client = ActivityMapHttpClient(client: inner);
      final response = await client.get(url, headers: {'User-Agent': 'BYND'});
      expect(response.bodyBytes, [1, 2, 3]);
      expect(response.headers['content-type'], 'image/png');
      inner.close();
    },
  );

  test('stalled headers time out and abort the underlying request', () async {
    var aborted = false;
    final inner = MockClient.streaming((request, _) async {
      await (request as http.Abortable).abortTrigger;
      aborted = true;
      throw http.RequestAbortedException();
    });
    final client = ActivityMapHttpClient(
      client: inner,
      timeout: const Duration(milliseconds: 20),
    );
    await expectLater(client.get(url), throwsA(isA<TimeoutException>()));
    await Future<void>.delayed(Duration.zero);
    expect(aborted, isTrue);
    inner.close();
  });

  test('timeout also covers a response body that never finishes', () async {
    final stream = StreamController<List<int>>();
    final inner = MockClient.streaming((request, _) async {
      (request as http.Abortable).abortTrigger!.then((_) {
        stream.addError(http.RequestAbortedException());
        stream.close();
      });
      return http.StreamedResponse(stream.stream, 200);
    });
    final client = ActivityMapHttpClient(
      client: inner,
      timeout: const Duration(milliseconds: 20),
    );
    await expectLater(client.get(url), throwsA(isA<TimeoutException>()));
    inner.close();
  });

  test(
    'a map gesture cancellation remains a cancellation, not a timeout',
    () async {
      final abort = Completer<void>();
      final inner = MockClient.streaming((request, _) async {
        await (request as http.Abortable).abortTrigger;
        throw http.RequestAbortedException();
      });
      final client = ActivityMapHttpClient(client: inner);
      final result = client.send(
        http.AbortableRequest('GET', url, abortTrigger: abort.future),
      );
      abort.complete();
      await expectLater(result, throwsA(isA<http.RequestAbortedException>()));
      inner.close();
    },
  );
}
