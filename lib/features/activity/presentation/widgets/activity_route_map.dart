import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../design_system/tokens/app_colors.dart';
import '../../application/activity_location_controller.dart';
import '../../../../l10n/app_localizations_context.dart';
import 'activity_map_tiles.dart';

export 'activity_map_tiles.dart'
    show activityDarkMapTiles, activityMapBackground;

/// 以真实定位为中心；未获得定位时保留深色背景，不展示虚构坐标。
class ActivityRouteMap extends StatefulWidget {
  const ActivityRouteMap({
    required this.location,
    this.footerHeight,
    this.controlsTop,
    super.key,
  });
  final ActivityLocationController location;
  final double? footerHeight;
  final double? controlsTop;

  @override
  State<ActivityRouteMap> createState() => _ActivityRouteMapState();
}

class _ActivityRouteMapState extends State<ActivityRouteMap> {
  final _map = MapController();
  static const _routeColor = Color(0xffff8d49);
  bool _ready = false;
  bool _following = true;
  late bool _hasMapPosition;

  @override
  void initState() {
    super.initState();
    _hasMapPosition = widget.location.mapCenter != null;
    widget.location.addListener(_follow);
  }

  @override
  void didUpdateWidget(covariant ActivityRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) {
      oldWidget.location.removeListener(_follow);
      widget.location.addListener(_follow);
      final hasPosition = widget.location.mapCenter != null;
      if (!hasPosition) _ready = false;
      _hasMapPosition = hasPosition;
      _following = true;
    }
    if (oldWidget.location != widget.location ||
        oldWidget.controlsTop != widget.controlsTop ||
        oldWidget.footerHeight != widget.footerHeight) {
      if (_ready) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _follow();
        });
      }
    }
  }

  void _follow() {
    final position = widget.location.mapMarker;
    final hasMapPosition = widget.location.mapCenter != null;
    if (_hasMapPosition != hasMapPosition) {
      _hasMapPosition = hasMapPosition;
      if (!hasMapPosition) _ready = false;
      setState(() {});
    }
    if (_ready && _following && position != null) {
      final target = LatLng(position.latitude, position.longitude);
      // Keep the fix above the live timer and bottom sheet. The preparation
      // view uses the prototype's 40% vertical anchor.
      final height = _map.camera.nonRotatedSize.height;
      final footer = widget.footerHeight;
      final top = widget.controlsTop;
      final offset = Offset(
        0,
        footer == null
            ? -height * .1
            : ((top == null ? 0 : top - 74) - footer) / 2,
      );
      final zoom = position.accuracy > 1000
          ? 11.0
          : position.accuracy > 300
          ? 13.0
          : position.accuracy > 50
          ? 15.0
          : 17.0;
      _map.move(target, zoom, offset: offset);
    }
  }

  @override
  void dispose() {
    widget.location.removeListener(_follow);
    _map.dispose();
    super.dispose();
  }

  bool get _needsRetry => !const {
    ActivityGpsStatus.off,
    ActivityGpsStatus.locating,
    ActivityGpsStatus.ready,
  }.contains(widget.location.status);

  @override
  Widget build(BuildContext context) {
    final position = widget.location.mapCenter;
    if (position == null) {
      return ColoredBox(
        color: activityMapBackground,
        child: widget.controlsTop == null
            ? null
            : ListenableBuilder(
                listenable: widget.location,
                builder: (context, _) => Stack(
                  children: [
                    if (_needsRetry)
                      Positioned(
                        right: 12,
                        top: widget.controlsTop,
                        child: IconButton(
                          tooltip: context.l10n.activityRecenter,
                          onPressed: widget.location.retry,
                          icon: const Icon(Icons.my_location),
                        ),
                      ),
                  ],
                ),
              ),
      );
    }
    final point = LatLng(position.latitude, position.longitude);
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        backgroundColor: activityMapBackground,
        initialCenter: point,
        initialZoom: position.accuracy > 1000
            ? 11
            : position.accuracy > 300
            ? 13
            : 15,
        onMapReady: () {
          _ready = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _follow();
          });
        },
        onPositionChanged: (_, hasGesture) {
          if (hasGesture && _following) setState(() => _following = false);
        },
      ),
      children: [
        ActivityMapTiles(
          compactNotice: widget.controlsTop != null,
          noticePadding: EdgeInsets.fromLTRB(
            12,
            widget.controlsTop ?? 188,
            72,
            0,
          ),
        ),
        // 地图底图保持稳定，只刷新依赖定位和轨迹的图层。
        ListenableBuilder(
          listenable: widget.location,
          builder: (context, _) => PolylineLayer(
            polylines: widget.location.displaySegments
                .where((segment) => segment.length > 1)
                .map(
                  (segment) => Polyline(
                    points: segment
                        .map((p) => LatLng(p.latitude, p.longitude))
                        .toList(),
                    color: _routeColor,
                    strokeWidth: 4,
                  ),
                )
                .toList(),
          ),
        ),
        ListenableBuilder(
          listenable: widget.location,
          builder: (context, _) {
            final current = widget.location.mapMarker;
            final approximate =
                widget.location.status == ActivityGpsStatus.lowAccuracy;
            final start =
                widget.location.displaySegments.firstOrNull?.firstOrNull;
            if (current == null && start == null) {
              return const SizedBox.shrink();
            }
            return MarkerLayer(
              markers: [
                if (start != null)
                  Marker(
                    point: LatLng(start.latitude, start.longitude),
                    width: 12,
                    height: 12,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.textSecondary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.textPrimary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                if (current != null)
                  Marker(
                    point: LatLng(current.latitude, current.longitude),
                    width: 36,
                    height: 36,
                    child: DecoratedBox(
                      key: ValueKey(
                        approximate ? 'map-approximate-fix' : 'map-current-fix',
                      ),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: approximate
                            ? _routeColor.withValues(alpha: .18)
                            : null,
                        border: approximate
                            ? Border.all(
                                color: _routeColor.withValues(alpha: .55),
                              )
                            : null,
                      ),
                      child: Center(
                        child: Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            color: _routeColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.textPrimary,
                              width: 1.8,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        Positioned(
          right: 12,
          top: widget.controlsTop ?? 210,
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
                if (widget.controlsTop != null && _needsRetry) {
                  widget.location.retry();
                }
              },
              icon: Icon(
                _following ? Icons.my_location : Icons.location_searching,
              ),
            ),
          ),
        ),
        Positioned(
          right: 6,
          top: widget.controlsTop == null ? 165 : null,
          bottom: widget.controlsTop == null
              ? null
              : (widget.footerHeight ?? 0) + 3,
          child: SizedBox(
            width: 96,
            height: 16,
            child: FittedBox(
              alignment: Alignment.centerRight,
              fit: BoxFit.scaleDown,
              child: const Text(
                'Powered by Esri',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 10, color: Colors.white70),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
