import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;

import '../../../../l10n/app_localizations_context.dart';
import '../../data/activity_map_http_client.dart';

const activityDarkMapTiles =
    'https://services.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}';
const activityFallbackMapTiles =
    'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}';
const activityMapBackground = Color(0xff171b1d);

/// Shared by live and saved routes; retry replaces only the basemap layer.
class ActivityMapTiles extends StatefulWidget {
  const ActivityMapTiles({
    this.noticePadding = const EdgeInsets.all(8),
    this.httpClient,
    super.key,
  });

  final EdgeInsets noticePadding;
  final http.Client? httpClient;

  @override
  State<ActivityMapTiles> createState() => _ActivityMapTilesState();
}

class _ActivityMapTilesState extends State<ActivityMapTiles> {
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

  void _tileFailed(int attempt) {
    if (!mounted || attempt != _attempt || _failed || _noticeScheduled) return;
    _noticeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || attempt != _attempt) return;
      _noticeScheduled = false;
      setState(() => _failed = true);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final attempt = _attempt;
    return Stack(
      children: [
        TileLayer(
          key: ValueKey(attempt),
          urlTemplate: activityDarkMapTiles,
          fallbackUrl: activityFallbackMapTiles,
          tileProvider: _provider,
          userAgentPackageName: 'com.byndhealth.app',
          evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
          errorTileCallback: (_, _, _) => _tileFailed(attempt),
        ),
        if (_failed)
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
                      IconButton(
                        key: const ValueKey('activity-retry-map'),
                        tooltip: context.l10n.activityRetryMap,
                        onPressed: () => setState(() {
                          _attempt++;
                          _failed = false;
                          _noticeScheduled = false;
                        }),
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
