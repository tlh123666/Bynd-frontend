import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../application/activity_location_controller.dart';
import '../../../../l10n/app_localizations_context.dart';

/// 以真实定位为中心；未获得定位时保留深色背景，不展示虚构坐标。
class ActivityRouteMap extends StatefulWidget {
  const ActivityRouteMap({required this.location, super.key});
  final ActivityLocationController location;

  @override
  State<ActivityRouteMap> createState() => _ActivityRouteMapState();
}

class _ActivityRouteMapState extends State<ActivityRouteMap> {
  final _map = MapController();
  bool _ready = false;
  bool _following = true;
  late bool _hasPosition;

  @override
  void initState() {
    super.initState();
    _hasPosition = widget.location.position != null;
    widget.location.addListener(_follow);
  }

  @override
  void didUpdateWidget(covariant ActivityRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) {
      oldWidget.location.removeListener(_follow);
      widget.location.addListener(_follow);
      _hasPosition = widget.location.position != null;
      _ready = false;
    }
  }

  void _follow() {
    final position = widget.location.position;
    if (_hasPosition != (position != null)) {
      _hasPosition = position != null;
      if (!_hasPosition) _ready = false;
      setState(() {});
    }
    if (_ready && _following && position != null) {
      _map.move(
        LatLng(position.latitude, position.longitude),
        _map.camera.zoom,
      );
    }
  }

  @override
  void dispose() {
    widget.location.removeListener(_follow);
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final position = widget.location.position;
    if (position == null) return const ColoredBox(color: Color(0xff171b1d));
    final point = LatLng(position.latitude, position.longitude);
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: point,
        initialZoom: 15,
        onMapReady: () {
          _ready = true;
          _follow();
        },
        onPositionChanged: (_, hasGesture) {
          if (hasGesture && _following) setState(() => _following = false);
        },
      ),
      children: [
        TileLayer(
          urlTemplate:
              'https://services.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}',
          userAgentPackageName: 'com.byndhealth.app',
        ),
        // 地图底图保持稳定，只刷新依赖定位和轨迹的图层。
        ListenableBuilder(
          listenable: widget.location,
          builder: (context, _) => PolylineLayer(
            polylines: widget.location.segments
                .where((segment) => segment.length > 1)
                .map(
                  (segment) => Polyline(
                    points: segment
                        .map((p) => LatLng(p.latitude, p.longitude))
                        .toList(),
                    color: const Color(0xffff8d49),
                    strokeWidth: 4,
                  ),
                )
                .toList(),
          ),
        ),
        ListenableBuilder(
          listenable: widget.location,
          builder: (context, _) {
            final current = widget.location.position;
            if (current == null) return const SizedBox.shrink();
            return MarkerLayer(
              markers: [
                Marker(
                  point: LatLng(current.latitude, current.longitude),
                  width: 20,
                  height: 20,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xffff8d49),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        Positioned(
          right: 12,
          top: 210,
          child: Material(
            color: const Color(0xcc20262b),
            shape: const CircleBorder(),
            child: IconButton(
              key: const ValueKey('activity-recenter-map'),
              tooltip: context.l10n.activityRecenter,
              color: Colors.white,
              onPressed: () {
                setState(() => _following = true);
                _follow();
              },
              icon: Icon(
                _following ? Icons.my_location : Icons.location_searching,
              ),
            ),
          ),
        ),
        const Positioned(
          right: 6,
          top: 165,
          child: Text(
            '© Esri',
            style: TextStyle(fontSize: 10, color: Colors.white70),
          ),
        ),
      ],
    );
  }
}
