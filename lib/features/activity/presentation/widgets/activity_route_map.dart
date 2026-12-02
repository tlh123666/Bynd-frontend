import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../application/activity_location_controller.dart';
import '../../../../l10n/app_localizations_context.dart';

/// 实时地图与已保存路线使用同一深色底图。
const activityDarkMapTiles =
    'https://services.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}';

/// 无定位、瓦片加载中或请求失败时保持与深色底图一致的背景。
const activityMapBackground = Color(0xff171b1d);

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
  late bool _hasMapPosition;

  @override
  void initState() {
    super.initState();
    _hasMapPosition = widget.location.lastKnownPosition != null;
    widget.location.addListener(_follow);
  }

  @override
  void didUpdateWidget(covariant ActivityRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) {
      oldWidget.location.removeListener(_follow);
      widget.location.addListener(_follow);
      final hasPosition = widget.location.lastKnownPosition != null;
      if (!hasPosition) _ready = false;
      _hasMapPosition = hasPosition;
      // 更新地图控制器必须等当前构建结束，避免在构建期间触发重绘。
      if (_ready) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _follow();
        });
      }
    }
  }

  void _follow() {
    final position = widget.location.position;
    final hasMapPosition = widget.location.lastKnownPosition != null;
    if (_hasMapPosition != hasMapPosition) {
      _hasMapPosition = hasMapPosition;
      if (!hasMapPosition) _ready = false;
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
    final position = widget.location.lastKnownPosition;
    if (position == null) return const ColoredBox(color: activityMapBackground);
    final point = LatLng(position.latitude, position.longitude);
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        backgroundColor: activityMapBackground,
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
          urlTemplate: activityDarkMapTiles,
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
