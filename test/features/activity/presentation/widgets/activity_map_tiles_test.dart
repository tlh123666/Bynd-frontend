import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_map_tiles.dart';

void main() {
  Future<void> settleTiles(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('failed primary tiles load from the same global basemap mirror', (
    tester,
  ) async {
    final hosts = <String>[];
    final client = MockClient((request) async {
      hosts.add(request.url.host);
      if (request.url.host == 'services.arcgisonline.com') {
        return http.Response('', 403);
      }
      return http.Response.bytes(TileProvider.transparentImage, 200);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(-15.79, -47.88),
              initialZoom: 15,
            ),
            children: [ActivityMapTiles(httpClient: client)],
          ),
        ),
      ),
    );
    await settleTiles(tester);
    expect(
      hosts,
      containsAll(['services.arcgisonline.com', 'server.arcgisonline.com']),
    );
    expect(find.byKey(const ValueKey('activity-retry-map')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    client.close();
  });

  testWidgets(
    'retry restores tiles without resetting the camera or route overlays',
    (tester) async {
      var failing = true;
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        return failing
            ? http.Response('', 503)
            : http.Response.bytes(TileProvider.transparentImage, 200);
      });
      final controller = MapController();
      final route = Polyline(
        points: [const LatLng(-15.79, -47.88), const LatLng(-15.791, -47.881)],
        strokeWidth: 4,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FlutterMap(
              mapController: controller,
              options: const MapOptions(
                initialCenter: LatLng(-15.79, -47.88),
                initialZoom: 15,
              ),
              children: [
                ActivityMapTiles(httpClient: client),
                PolylineLayer(polylines: [route]),
              ],
            ),
          ),
        ),
      );
      await settleTiles(tester);
      final before = requests;
      final center = controller.camera.center;
      expect(find.byKey(const ValueKey('activity-retry-map')), findsOneWidget);
      failing = false;
      await tester.tap(find.byKey(const ValueKey('activity-retry-map')));
      await settleTiles(tester);
      expect(requests, greaterThan(before));
      expect(find.byKey(const ValueKey('activity-retry-map')), findsNothing);
      expect(controller.camera.center, center);
      expect(
        tester
            .widget<PolylineLayer>(find.byType(PolylineLayer))
            .polylines
            .single,
        same(route),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      client.close();
    },
  );
}
