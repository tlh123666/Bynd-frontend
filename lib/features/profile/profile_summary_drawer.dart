import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/storage/account_cache.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations_context.dart';
import 'profile_reference_icon.dart';

/// The website's right-hand personal summary. Its header opens Seu perfil.
class ProfileSummaryDrawer extends StatefulWidget {
  const ProfileSummaryDrawer({
    super.key,
    required this.visible,
    required this.onClose,
    required this.onProfile,
    this.initialProfile = const {},
    this.api,
    this.profileCache,
    this.summaryCache,
  });
  final bool visible;
  final VoidCallback onClose, onProfile;
  final Map<String, dynamic> initialProfile;
  final ApiClient? api;
  final AccountCache? profileCache, summaryCache;
  @override
  State<ProfileSummaryDrawer> createState() => _ProfileSummaryDrawerState();
}

class _ProfileSummaryDrawerState extends State<ProfileSummaryDrawer> {
  late final _api = widget.api ?? ApiClient.configured();
  late final _profileCache = widget.profileCache ?? AccountCache('profile.v1');
  late final _summaryCache =
      widget.summaryCache ?? AccountCache('profile.summary.v1');
  Map<String, dynamic> _profile = {}, _summary = {};
  DateTime? _lastLoaded;
  bool _loading = false, _failed = false;
  String t(String pt, String en) =>
      context.l10n.localeName.startsWith('en') ? en : pt;
  @override
  void initState() {
    super.initState();
    if (widget.visible) unawaited(_load());
  }

  @override
  void didUpdateWidget(ProfileSummaryDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) unawaited(_load());
  }

  @override
  void dispose() {
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _load({bool force = false}) async {
    if (_loading) return;
    setState(() => _loading = true);
    final profile = await _profileCache.read(),
        summary = await _summaryCache.read();
    if (!mounted) return;
    setState(() {
      _profile = Map<String, dynamic>.from(profile?['profile'] as Map? ?? {});
      _summary = Map<String, dynamic>.from(summary?['summary'] as Map? ?? {});
    });
    if (!force &&
        _lastLoaded != null &&
        DateTime.now().difference(_lastLoaded!) < const Duration(minutes: 5)) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _failed = false;
    });
    await Future.wait([
      () async {
        try {
          final data = await _api.request('GET', ApiEndpoints.userProfile);
          if (!mounted) return;
          setState(() => _profile = data);
          await _profileCache.merge({'profile': data});
        } catch (_) {
          if (mounted) setState(() => _failed = true);
        }
      }(),
      () async {
        try {
          final data = await _api.request('GET', ApiEndpoints.profileSummary);
          if (!mounted) return;
          setState(() => _summary = data);
          await _summaryCache.merge({'summary': data});
        } catch (_) {
          if (mounted) setState(() => _failed = true);
        }
      }(),
    ]);
    if (mounted) {
      setState(() {
        _loading = false;
        if (!_failed) _lastLoaded = DateTime.now();
      });
    }
  }

  String _number(num? n) => n == null
      ? '—'
      : n.round().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => t('.', ','),
        );
  String _sleep(num? value) => value == null
      ? '—'
      : '${value.toInt() ~/ 60}h${(value.toInt() % 60).toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) {
    final profile = {
      ...widget.initialProfile,
      ..._profile,
      ...Map<String, dynamic>.from(
        _profileCache.peek?['profile'] as Map? ?? {},
      ),
    };
    final birth = DateTime.tryParse('${profile['birthDate'] ?? ''}'),
        now = DateTime.now();
    final age = birth == null
        ? null
        : now.year -
              birth.year -
              ((now.month < birth.month ||
                      now.month == birth.month && now.day < birth.day)
                  ? 1
                  : 0);
    final joined = DateTime.tryParse('${profile['createdAt'] ?? ''}');
    final caption = [
      if (age != null) '$age ${t('anos', 'years')}',
      if (joined != null) profileSinceLabel(context, joined),
    ].join(' · ');
    final records = (_summary['records'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final duration = AppMotion.enabled(context)
        ? AppMotion.drawer
        : Duration.zero;
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !widget.visible,
        child: Stack(
          children: [
            AnimatedOpacity(
              opacity: widget.visible ? 1 : 0,
              duration: duration,
              child: BackdropFilter(
                // 原型 .ml-veu: rgba(0,0,0,.35) + backdrop-filter blur(14px)。
                // 先把底层首页糊成色块，抽屉里的文字才不会透出来。
                filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: GestureDetector(
                  key: const Key('profile-summary-scrim'),
                  onTap: widget.onClose,
                  child: const ColoredBox(
                    color: AppColors.drawerVeil,
                    child: SizedBox.expand(),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: .7,
                heightFactor: 1,
                child: AnimatedSlide(
                  offset: widget.visible ? Offset.zero : const Offset(1.02, 0),
                  duration: duration,
                  curve: AppMotion.drawerCurve,
                  child: AppFrostedSurface(
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(28),
                    ),
                    // 原型 --vidro-bg rgba(20,24,30,.34) + blur(14px) saturate(150%)。
                    // 底层文字由上面的 scrim 模糊掉，抽屉本身保持 34% 玻璃感。
                    blurSigma: 14,
                    saturation: 1.5,
                    tintColor: AppColors.sheetGlassTint,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        border: Border(
                          left: BorderSide(color: Color(0x14FFFFFF)),
                        ),
                      ),
                      child: ListView(
                        primary: false,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          math.max(20, MediaQuery.paddingOf(context).top) + 20,
                          16,
                          28 + MediaQuery.paddingOf(context).bottom,
                        ),
                        children: [
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: const Key('profile-summary-open-profile'),
                              onTap: widget.onProfile,
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x0DFFFFFF),
                                      Color(0x05FFFFFF),
                                    ],
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    ProfileReferenceAvatar(
                                      name: '${profile['fullName'] ?? 'BYND'}',
                                      photo: profile['avatarUrl'] as String?,
                                      size: 40,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${profile['fullName'] ?? 'BYND'}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontFamily:
                                                  AppFontFamilies.urbanist,
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textPrimary,
                                              decoration: TextDecoration.none,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            caption,
                                            style: const TextStyle(
                                              fontFamily:
                                                  AppFontFamilies.urbanist,
                                              fontSize: 12,
                                              color: AppColors.textHalf,
                                              decoration: TextDecoration.none,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const ProfileReferenceGlyph('next'),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          _heading(t('SEU RESUMO', 'YOUR SUMMARY')),
                          _group([
                            _item(
                              Icons.calendar_today_outlined,
                              t('Dias de BYND', 'Days with BYND'),
                              _number(_summary['daysBynd'] as num?),
                            ),
                            _item(
                              Icons.fitness_center_outlined,
                              t('Treinos', 'Workouts'),
                              _number(_summary['workouts'] as num?),
                            ),
                            _item(
                              Icons.route_outlined,
                              t('Distância', 'Distance'),
                              _number(
                                (_summary['distanceMeters'] as num?) == null
                                    ? null
                                    : (_summary['distanceMeters'] as num) /
                                          1000,
                              ),
                              'km',
                            ),
                            _item(
                              Icons.bed_outlined,
                              t('Horas de sono', 'Hours of sleep'),
                              _number(
                                (_summary['sleepMinutes'] as num?) == null
                                    ? null
                                    : (_summary['sleepMinutes'] as num) / 60,
                              ),
                              'h',
                            ),
                            _item(
                              Icons.local_fire_department_outlined,
                              t('Calorias ativas', 'Active calories'),
                              _number(_summary['activeCalories'] as num?),
                              'kcal',
                            ),
                          ]),
                          _heading(t('SEUS RECORDES', 'YOUR PERSONAL RECORDS')),
                          _group([
                            for (final key in ['sleep', 'hrv', 'rhr'])
                              _item(
                                key == 'sleep'
                                    ? Icons.nightlight_outlined
                                    : key == 'hrv'
                                    ? Icons.monitor_heart_outlined
                                    : Icons.favorite_border,
                                key == 'sleep'
                                    ? t('Sono mais longo', 'Longest sleep')
                                    : key == 'hrv'
                                    ? t('VFC', 'HRV')
                                    : t('FC repouso', 'Resting HR'),
                                _recordValue(records, key),
                                key == 'sleep'
                                    ? ''
                                    : key == 'hrv'
                                    ? 'ms'
                                    : 'bpm',
                              ),
                          ]),
                          if (_loading)
                            const Padding(
                              padding: EdgeInsets.only(top: 18),
                              child: Center(
                                child: AppLoadingIndicator(
                                  size: 18,
                                  showLabel: false,
                                ),
                              ),
                            ),
                          if (_failed && !_loading)
                            TextButton(
                              onPressed: () => _load(force: true),
                              child: Text(t('Tentar novamente', 'Try again')),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _recordValue(List<Map> records, String key) {
    final matches = records.where((r) => r['key'] == key);
    if (matches.isEmpty) return '—';
    final value = matches.first['value'] as num?;
    return key == 'sleep' ? _sleep(value) : _number(value);
  }

  Widget _heading(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 24, 2, 10),
    child: Text(
      title,
      style: const TextStyle(
        fontFamily: AppFontFamilies.urbanist,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        // 原型 .ml-g p: #f4f5f7b8, letter-spacing .14em。
        color: Color(0xB8F4F5F7),
        letterSpacing: 1.54,
        decoration: TextDecoration.none,
      ),
    ),
  );
  Widget _group(List<Widget> children) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x0DFFFFFF), Color(0x05FFFFFF)],
      ),
    ),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: Color(0x14FFFFFF)),
          children[i],
        ],
      ],
    ),
  );
  Widget _item(IconData icon, String label, String value, [String unit = '']) =>
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            _ProfileSummaryIcon(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: AppFontFamilies.urbanist,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .24,
              ),
              child: Text.rich(
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontFamily: AppFontFamilies.urbanist,
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textPrimary,
                    decoration: TextDecoration.none,
                  ),
                  children: [
                    if (unit.isNotEmpty)
                      TextSpan(
                        text: ' $unit',
                        style: const TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          fontSize: 13,
                          color: AppColors.textHalf,
                        ),
                      ),
                  ],
                ),
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
}

class _ProfileSummaryIcon extends StatelessWidget {
  const _ProfileSummaryIcon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final path = switch (icon) {
      Icons.calendar_today_outlined => 'M5 6h14v14H5zM5 10h14M9 3v4M15 3v4',
      Icons.fitness_center_outlined =>
        'M6.5 7h2v10h-2zM15.5 7h2v10h-2zM8.5 12h7M4 9.5v5M20 9.5v5',
      Icons.route_outlined =>
        'M6 19a2 2 0 1 0 0-4 2 2 0 0 0 0 4zM18 9a2 2 0 1 0 0-4 2 2 0 0 0 0 4zM8 17h6a3 3 0 0 0 0-6h-4a3 3 0 0 1 0-6h6',
      Icons.bed_outlined =>
        'M3 18V7M3 14h18v4M21 14v-2a3 3 0 0 0-3-3h-7v5M7 12.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3z',
      Icons.local_fire_department_outlined =>
        'M12 21c3.9 0 6.5-2.6 6.5-6.2 0-3.6-2.8-5.8-4-9.3-.4 2.2-1.6 3.4-2.9 4.1C11.4 7.6 10.4 5.2 8.5 3.5c.3 3.4-3 5.9-3 10.9C5.5 18.2 8.1 21 12 21z',
      Icons.nightlight_outlined =>
        'M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z',
      Icons.monitor_heart_outlined => 'M3 12h3.5l2-5 3.5 10 2.5-7 1.5 2H21',
      _ =>
        'M12 19.5s-7.5-4.6-7.5-10.1A4.1 4.1 0 0 1 12 7a4.1 4.1 0 0 1 7.5 2.4c0 5.5-7.5 10.1-7.5 10.1z',
    };
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" fill="none" stroke="#f4f5f7b8" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="$path"/></svg>',
      width: 20,
      height: 20,
    );
  }
}
