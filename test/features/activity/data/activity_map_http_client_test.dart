import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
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

  test('successful tile remains available after network failure', () async {
    var requests = 0;
    final inner = MockClient((request) async {
      requests++;
      return http.Response.bytes(
        TileProvider.transparentImage,
        200,
        headers: {'content-type': 'image/png'},
      );
    });
    final client = ActivityMapHttpClient(client: inner);
    final first = await client.get(url);
    final second = await client.get(url);
    expect(first.bodyBytes, second.bodyBytes);
    expect(second.headers['content-type'], 'image/png');
    expect(requests, 1);
    client.close();
    inner.close();
  });

  test('HTTP 200 error content is not retained as a successful tile', () async {
    var requests = 0;
    final inner = MockClient((_) async {
      requests++;
      return http.Response(
        'Map data not available',
        200,
        headers: {'content-type': 'image/png'},
      );
    });
    final client = ActivityMapHttpClient(client: inner);
    await client.get(url);
    await client.get(url);
    expect(requests, 2);
    client.close();
    inner.close();
  });

  test(
    'tile cache is bounded to 256 entries, evicting the oldest first',
    () async {
      // 使用真实图片魔数（PNG）确保缓存判定命中，避免被 _looksLikeImage 拒绝。
      final png = TileProvider.transparentImage;
      var requests = 0;
      final inner = MockClient((request) async {
        requests++;
        return http.Response.bytes(
          png,
          200,
          headers: {'content-type': 'image/png'},
        );
      });
      final client = ActivityMapHttpClient(client: inner);

      // 填满 256 个不同 URL。
      for (var i = 0; i < 256; i++) {
        await client.get(Uri.parse('https://example.test/tile/$i'));
      }
      expect(requests, 256);

      // 第 257 个新 URL 触发淘汰；最旧的 tile/0 被逐出。
      await client.get(Uri.parse('https://example.test/tile/256'));
      expect(requests, 257);

      // 重新请求最旧的 tile/0：已不在缓存，需重新发网络请求。
      await client.get(Uri.parse('https://example.test/tile/0'));
      expect(requests, 258);

      // 仍在缓存内的 tile/256 命中缓存，不再发请求。
      await client.get(Uri.parse('https://example.test/tile/256'));
      expect(requests, 258);

      client.close();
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
