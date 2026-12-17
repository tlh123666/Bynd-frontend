import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;

import '../../../../core/config/app_config.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../data/activity_map_http_client.dart';

/// Esri ArcGIS Location Platform 深色底图（dark-gray）。
/// API key 来自 [AppConfig.esriBasemapApiKey]（.env 或 --dart-define 注入）。
String get activityDarkMapTiles => _tiles(AppConfig.current.esriBasemapApiKey);
String _tiles(String key) =>
    'https://static-map-tiles-api.arcgis.com/arcgis/rest/services/'
    'static-basemap-tiles-service/v1/arcgis/dark-gray/static/tile/'
    '{z}/{y}/{x}?token=${Uri.encodeQueryComponent(key)}';
const activityMapBackground = Color(0xff171b1d);

/// Shared by live and saved routes; retry replaces only the basemap layer.
class ActivityMapTiles extends StatefulWidget {
  const ActivityMapTiles({
    this.compactNotice = false,
    this.noticePadding = const EdgeInsets.all(8),
    this.httpClient,
    this.basemapKey,
    super.key,
  });

  final EdgeInsets noticePadding;
  final bool compactNotice;
  final http.Client? httpClient;
  final String? basemapKey;

  @override
  State<ActivityMapTiles> createState() => _ActivityMapTilesState();
}

class _ActivityMapTilesState extends State<ActivityMapTiles>
    with WidgetsBindingObserver {
  late final _client = ActivityMapHttpClient(client: widget.httpClient);
  late final _provider = NetworkTileProvider(
    httpClient: _client,
    // A failed native cache-directory initialisation can otherwise leave
    // getTile waiting forever, before any network request is even sent.
    cachingProvider: const DisabledMapCachingProvider(),
    attemptDecodeOfHttpErrorResponses: false,
  );
  int _attempt = 0;
  bool _failed = false;
  bool _noticeScheduled = false;
  Timer? _retryTimer;
  int _automaticRetries = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _failed) _retry();
  }

  void _retry() {
    _retryTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _attempt++;
      _failed = false;
      _noticeScheduled = false;
    });
  }

  void _tileFailed(int attempt, Object error) {
    if (!mounted || attempt != _attempt || _failed || _noticeScheduled) return;
    if (kDebugMode) debugPrint('Map tile failed: ${error.runtimeType}');
    _noticeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || attempt != _attempt) return;
      _noticeScheduled = false;
      setState(() => _failed = true);
      if (_automaticRetries < 3) {
        final seconds = 8 * (1 << _automaticRetries++);
        _retryTimer?.cancel();
        _retryTimer = Timer(Duration(seconds: seconds), _retry);
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _retryTimer?.cancel();
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final attempt = _attempt;
    final key = (widget.basemapKey ?? AppConfig.current.esriBasemapApiKey)
        .trim();
    return Stack(
      children: [
        if (key.isNotEmpty)
          TileLayer(
            key: ValueKey(attempt),
            urlTemplate: _tiles(key),
            tileProvider: _provider,
            userAgentPackageName: 'com.byndhealth.app',
            errorImage: MemoryImage(TileProvider.transparentImage),
            evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
            errorTileCallback: (_, error, _) {
              _tileFailed(attempt, error);
            },
          ),
        if ((_failed || key.isEmpty) && widget.compactNotice)
          Positioned(
            top: widget.noticePadding.top,
            left: widget.noticePadding.left,
            child: Material(
              shape: const CircleBorder(),
              color: activityMapBackground,
              child: key.isEmpty
                  ? Tooltip(
                      message: context.l10n.activityMapLoadFailed,
                      child: const SizedBox.square(
                        dimension: 48,
                        child: Icon(Icons.map_outlined),
                      ),
                    )
                  : IconButton(
                      key: const ValueKey('activity-retry-map'),
                      tooltip: context.l10n.activityRetryMap,
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                    ),
            ),
          )
        else if (_failed || key.isEmpty)
          Positioned(
            top: widget.noticePadding.top,
            left: widget.noticePadding.left,
            right: widget.noticePadding.right,
            child: Semantics(
              liveRegion: true,
              child: Material(
                color: const Color(0xf020262b),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.map_outlined, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.activityMapLoadFailed,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      if (key.isNotEmpty)
                        IconButton(
                          key: const ValueKey('activity-retry-map'),
                          tooltip: context.l10n.activityRetryMap,
                          onPressed: _retry,
                          icon: const Icon(Icons.refresh),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
