import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:printing/printing.dart';

import '../../core/auth/auth_scope.dart';
import '../../core/auth/auth_session.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../design_system/components/app_reference_page.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_locale_controller.dart';
import '../../l10n/app_localizations_context.dart';
import '../../l10n/language_picker_sheet.dart';
import '../auth/presentation/account_deletion_button.dart';
import '../auth/presentation/legal_document_page.dart';
import '../device/application/device_controller.dart';
import '../device/application/device_scope.dart';
import '../device/domain/device_models.dart';
import '../device/presentation/pages/device_firmware_page.dart';
import '../device/presentation/pages/device_information_page.dart';
import '../device/presentation/pages/device_pairing_page.dart';
import '../device/presentation/widgets/band_action_confirmation.dart';
import '../membership/presentation/pages/subscription_page.dart';
import '../sleep/application/sleep_reminders.dart';
import '../sleep/application/sleep_report.dart';
import '../sleep/data/demo_sleep_repository.dart';
import '../sleep/data/remote_sleep_repository.dart';
import '../sleep/domain/sleep_models.dart';
import '../sleep/presentation/sheets/sleep_preferences_sheet.dart';
import 'account_email_page.dart';

class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({super.key});

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  String? _deviceId;
  String? _wristSide;
  bool _checkingFaceId = false;
  bool _confirmingBandAction = false;
  bool _editingReminder = false;
  bool _reporting = false;
  String _query = '';
  SleepRepository? _sleep;
  Future<List<Map<String, dynamic>>>? _plans;
  final _appVersion = PackageInfo.fromPlatform().then<String?>(
    (info) => info.version,
    onError: (Object _) => null,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final device = DeviceScope.maybeOf(context)?.device;
    if (_deviceId != device?.id) {
      _deviceId = device?.id;
      _wristSide = null;
      if (device != null && !DeviceScope.of(context).isDemo) {
        _readWrist(device.id).then((side) {
          if (mounted && _deviceId == device.id) {
            setState(() => _wristSide = side);
          }
        });
      }
    }
    if (_sleep == null) {
      if (AppConfig.current.demoData) {
        _sleep = DemoSleepRepository();
      } else if (AuthScope.maybeOf(context)?.isAuthenticated == true) {
        _sleep = RemoteSleepRepository(
          ApiClient.configured(),
          session: AuthSession.instance,
        );
      }
      _plans = _sleep?.plans();
    }
  }

  @override
  void dispose() {
    _sleep?.dispose();
    super.dispose();
  }

  Future<String?> _readWrist(String id) async {
    final client = ApiClient.configured();
    try {
      final data = await client.request('GET', _devicePath(id));
      return data['wristSide'] as String?;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  Future<T?> _open<T>(Widget page) =>
      Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

  Future<void> _chooseWrist(DeviceSnapshot device, String? current) async {
    final saved = await _open<String>(
      BandWristPage(device: device, initial: current),
    );
    if (mounted && saved != null && _deviceId == device.id) {
      setState(() => _wristSide = saved);
    }
  }

  Future<void> _toggleFaceId(bool enabled) async {
    final auth = AuthScope.of(context);
    final l = context.l10n;
    setState(() => _checkingFaceId = true);
    try {
      if (!await auth.faceId.available()) {
        if (mounted) AppNotice.error(context, l.settingsFaceIdUnavailable);
      } else if (!await auth.setFaceId(enabled, l.settingsFaceIdReason)) {
        if (mounted) AppNotice.error(context, l.settingsFaceIdError);
      }
    } catch (_) {
      if (mounted) AppNotice.error(context, l.settingsFaceIdError);
    } finally {
      if (mounted) setState(() => _checkingFaceId = false);
    }
  }

  Future<void> _bandAction(
    DeviceController controller,
    BandAction action,
  ) async {
    if (_confirmingBandAction) return;
    _confirmingBandAction = true;
    try {
      await confirmBandAction(context, controller, action);
    } finally {
      _confirmingBandAction = false;
    }
  }

  Future<void> _signOut() async {
    final auth = AuthScope.of(context);
    final owner = auth.userId;
    final l = context.l10n;
    final accepted = await AppConfirmationSheet.show(
      context,
      title: l.authSignOutTitle,
      message: l.authSignOutBody,
      confirmLabel: l.authSignOutConfirm,
      cancelLabel: l.authCancel,
    );
    if (accepted && mounted && auth.userId == owner) await auth.logout();
  }

  Future<void> _reminder({Map<String, dynamic>? plan, bool? enabled}) async {
    final sleep = _sleep;
    if (sleep == null || _editingReminder) return;
    final locale = Localizations.localeOf(context);
    final l = context.l10n;
    final token = AuthSession.instance.accessToken;
    setState(() => _editingReminder = true);
    try {
      if (plan != null && enabled != null) {
        final native =
            sleep is! DemoSleepRepository && SleepReminders.instance.supported;
        if (native &&
            enabled &&
            !await SleepReminders.instance.requestPermission()) {
          if (mounted && AuthSession.instance.accessToken == token) {
            AppNotice.error(context, l.settingsNotificationPermission);
          }
          return;
        }
        if (!mounted || AuthSession.instance.accessToken != token) return;
        await sleep.savePlan({...plan, 'enabled': enabled});
        if (!mounted || AuthSession.instance.accessToken != token) return;
        setState(() => _plans = sleep.plans());
        if (native) {
          try {
            final plans = await _plans!;
            if (mounted && AuthSession.instance.accessToken == token) {
              await SleepReminders.instance.apply(
                plans,
                portuguese: locale.languageCode == 'pt',
              );
            }
          } catch (_) {
            if (mounted && AuthSession.instance.accessToken == token) {
              AppNotice.show(
                context,
                kind: AppNoticeKind.warning,
                message: l.settingsReminderScheduleError,
              );
            }
          }
        }
      } else {
        final data = await sleep.load(
          DateUtils.dateOnly(DateTime.now()),
          locale.toLanguageTag(),
        );
        if (!mounted || AuthSession.instance.accessToken != token) return;
        if (data.unavailable.contains('preferences')) {
          throw StateError('Preferences unavailable');
        }
        await showAppContentSheet<void>(
          context,
          (_) => SleepReminderEditor(
            repository: sleep,
            preference: data.preferences,
            plan: plan,
          ),
          glass: true,
        );
        if (mounted && AuthSession.instance.accessToken == token) {
          setState(() => _plans = sleep.plans());
        }
      }
    } catch (_) {
      if (mounted && AuthSession.instance.accessToken == token) {
        AppNotice.error(context, l.settingsReminderError);
      }
    } finally {
      if (mounted) setState(() => _editingReminder = false);
    }
  }

  Future<void> _sleepReport() async {
    final sleep = _sleep;
    if (sleep == null || _reporting) return;
    final locale = Localizations.localeOf(context);
    final l = context.l10n;
    final token = AuthSession.instance.accessToken;
    final render = context.findRenderObject();
    final bounds = render is RenderBox
        ? render.localToGlobal(Offset.zero) & render.size
        : null;
    setState(() => _reporting = true);
    try {
      final date = DateUtils.dateOnly(DateTime.now());
      var trend = await sleep.trend(date, 30);
      if (trend.locked) trend = await sleep.trend(date, 7);
      if (!mounted || AuthSession.instance.accessToken != token) return;
      if (!trend.days.any((day) => day['hasData'] == true)) {
        AppNotice.show(
          context,
          kind: AppNoticeKind.info,
          message: l.settingsReportEmpty,
        );
        return;
      }
      final bytes = await buildSleepReport(
        trend,
        portuguese: locale.languageCode == 'pt',
        demo: sleep is DemoSleepRepository,
      );
      if (mounted && AuthSession.instance.accessToken == token) {
        await Printing.sharePdf(
          bytes: bytes,
          filename: 'BYND-sleep-${sleepDate(date)}.pdf',
          bounds: bounds,
        );
      }
    } catch (_) {
      if (mounted && AuthSession.instance.accessToken == token) {
        AppNotice.error(context, l.settingsReportError);
      }
    } finally {
      if (mounted) setState(() => _reporting = false);
    }
  }

  List<_SettingsRow> _sleepRows(
    AsyncSnapshot<List<Map<String, dynamic>>> snapshot,
  ) {
    final l = context.l10n;
    if (snapshot.hasError) {
      return [
        _SettingsRow(
          title: l.settingsWindDown,
          subtitle: l.settingsReminderError,
          onTap: () => setState(() => _plans = _sleep?.plans()),
        ),
      ];
    }
    final plans = snapshot.data;
    if (plans == null || plans.isEmpty) {
      return [
        _SettingsRow(
          title: l.settingsWindDown,
          subtitle: _sleep == null ? l.settingsUnavailable : null,
          trailing: _SettingsSwitch(
            value: false,
            onChanged: _sleep != null && plans != null && !_editingReminder
                ? (_) => _reminder()
                : null,
          ),
          onTap: _sleep != null && plans != null && !_editingReminder
              ? () => _reminder()
              : null,
        ),
      ];
    }
    return [
      for (final plan in plans)
        _SettingsRow(
          title: l.settingsWindDown,
          subtitle: l.settingsWindDownLead(
            (plan['remindBeforeMinutes'] as num?)?.toInt() ?? 0,
          ),
          trailing: _SettingsSwitch(
            value: plan['enabled'] == true,
            onChanged: _editingReminder
                ? null
                : (enabled) => _reminder(plan: plan, enabled: enabled),
          ),
          onTap: _editingReminder ? null : () => _reminder(plan: plan),
        ),
      if (plans.length < 5)
        _SettingsRow(
          title: l.settingsAddReminder,
          onTap: _editingReminder ? null : () => _reminder(),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final controller = DeviceScope.maybeOf(context);
    final device = controller?.device;
    final auth = AuthScope.maybeOf(context);
    final locale = AppLocaleScope.maybeOf(context);
    VoidCallback? whenPaired(VoidCallback action) =>
        device == null ? null : action;
    _SettingsRow unavailable(String title) =>
        _SettingsRow(title: title, subtitle: l.settingsUnavailable);
    final query = _searchText(_query.trim());
    final showDelete =
        auth?.isAuthenticated == true &&
        _searchText(l.authDeleteAccount).contains(query);
    return AppReferencePage(
      title: l.settings,
      headerTopSpacing: 12,
      body: (inset) => FutureBuilder(
        future: _plans,
        builder: (context, snapshot) {
          final groups = <(String?, List<_SettingsRow>, String?)>[
            (
              l.settingsBand,
              [
                if (controller != null && device == null)
                  _SettingsRow(
                    icon: Icons.watch_outlined,
                    title: l.settingsBandNone,
                    onTap: () => _open<void>(const DevicePairingPage()),
                  ),
                _SettingsRow(
                  icon: Icons.watch_outlined,
                  title: l.settingsWrist,
                  value: _wristLabel(context, _wristSide),
                  onTap: device != null && controller?.isDemo == false
                      ? () => _chooseWrist(device, _wristSide)
                      : () => AppNotice.show(
                          context,
                          kind: AppNoticeKind.info,
                          message: device == null
                              ? l.settingsBandPairFirst
                              : l.settingsUnavailable,
                        ),
                ),
                _SettingsRow(
                  icon: Icons.vibration,
                  title: l.settingsVibration,
                  value: l.settingsUnavailable,
                  onTap: () => _open<void>(const BandVibrationPage()),
                ),
              ],
              l.settingsVibrationHint,
            ),
            (
              null,
              [
                _SettingsRow(
                  title: l.settingsBandVersion,
                  value: _knownDeviceValue(device?.firmwareVersion),
                ),
                _SettingsRow(
                  title: l.settingsBandSerial,
                  value: _knownDeviceValue(device?.serialNumber),
                ),
              ],
              null,
            ),
            (
              null,
              [
                _SettingsRow(
                  title: l.settingsBandUpdate,
                  onTap: whenPaired(
                    () => _open<void>(const DeviceFirmwarePage()),
                  ),
                ),
                _SettingsRow(
                  title: l.settingsBandReplace,
                  onTap: whenPaired(
                    () => _open<void>(const DevicePairingPage()),
                  ),
                ),
                _SettingsRow(
                  title: l.settingsBandUnpair,
                  onTap: whenPaired(
                    () => _bandAction(controller!, BandAction.unpair),
                  ),
                ),
                _SettingsRow(
                  title: l.settingsBandRestart,
                  onTap: whenPaired(
                    () => _bandAction(controller!, BandAction.restart),
                  ),
                ),
                _SettingsRow(
                  title: l.settingsBandSafety,
                  onTap: controller == null
                      ? null
                      : () => _open<void>(
                          const DeviceInformationPage(safety: true),
                        ),
                ),
              ],
              null,
            ),
            (
              null,
              [
                _SettingsRow(
                  title: l.deviceEraseTitle,
                  danger: true,
                  onTap: whenPaired(
                    () => _bandAction(controller!, BandAction.erase),
                  ),
                ),
              ],
              null,
            ),
            (
              l.settingsSleepNotices,
              [..._sleepRows(snapshot), unavailable(l.settingsMorningSummary)],
              null,
            ),
            (
              l.settingsRecoveryNotices,
              [
                unavailable(l.settingsMorningSummary),
                unavailable(l.vitalityLowNotice),
              ],
              null,
            ),
            (
              l.settingsEnergyNotices,
              [
                unavailable(l.settingsEnergyPeak),
                unavailable(l.settingsEnergyDip),
              ],
              null,
            ),
            (
              l.settingsLabNotices,
              [
                unavailable(l.settingsNextLabTest),
                unavailable(l.settingsLabMarker),
              ],
              null,
            ),
            (
              l.settingsYourData,
              [
                _SettingsRow(
                  icon: Icons.description_outlined,
                  title: l.settingsSleepReport,
                  value: _reporting ? l.deviceFirmwareWait : 'PDF',
                  onTap: _reporting || _sleep == null ? null : _sleepReport,
                ),
              ],
              l.settingsSleepReportHint,
            ),
            (
              l.account,
              [
                _SettingsRow(
                  icon: Icons.mail_outline,
                  title: l.authEmailLabel,
                  value: auth?.email,
                  onTap: auth?.isAuthenticated == true
                      ? () => _open<void>(const AccountEmailPage())
                      : null,
                ),
                _SettingsRow(
                  icon: Icons.face,
                  title: l.settingsFaceId,
                  subtitle: auth?.faceId.platformSupported == true
                      ? null
                      : l.settingsFaceIdUnavailable,
                  trailing: auth?.faceId.platformSupported == true
                      ? _SettingsSwitch(
                          value: auth!.faceIdEnabled,
                          onChanged: _checkingFaceId || !auth.isAuthenticated
                              ? null
                              : _toggleFaceId,
                        )
                      : null,
                ),
                _SettingsRow(
                  icon: Icons.workspace_premium_outlined,
                  title: l.goalSubscription,
                  onTap: () => _open<void>(const SubscriptionPage()),
                ),
              ],
              null,
            ),
            (
              null,
              [
                if (locale != null)
                  _SettingsRow(
                    icon: Icons.language,
                    title: l.languageMenu,
                    onTap: () => AppFrostedModalSheet.show<void>(
                      context,
                      builder: (_) => LanguagePickerSheet(
                        selectedLocale: locale.locale,
                        onSelected: locale.setLocale,
                      ),
                    ),
                  ),
                for (final document in LegalDocument.values)
                  _SettingsRow(
                    icon: document == LegalDocument.terms
                        ? Icons.description_outlined
                        : Icons.privacy_tip_outlined,
                    title: document.title(l),
                    onTap: () => document.open(context),
                  ),
              ],
              null,
            ),
            if (auth?.isAuthenticated == true)
              (
                null,
                [
                  _SettingsRow(
                    icon: Icons.logout,
                    title: l.authSignOutConfirm,
                    onTap: _signOut,
                  ),
                ],
                null,
              ),
          ];
          final results = [
            for (final (title, rows, hint) in groups)
              (
                title,
                rows
                    .where(
                      (row) => _searchText(
                        [
                          title,
                          row.title,
                          row.subtitle,
                        ].whereType<String>().join(' '),
                      ).contains(query),
                    )
                    .toList(),
                hint,
              ),
          ];
          return ListView(
            padding: EdgeInsets.fromLTRB(16, inset + 14, 16, 32),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              TextField(
                onChanged: (query) => setState(() => _query = query),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, size: 20),
                  hintText: l.settingsSearch,
                  filled: true,
                  fillColor: AppHealthStyle.surface,
                  border: OutlineInputBorder(
                    borderRadius: AppRadii.pillBorder,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (!showDelete && results.every((group) => group.$2.isEmpty))
                _SectionTitle(l.settingsSearchEmpty),
              for (final (title, rows, hint) in results)
                if (rows.isNotEmpty) ...[
                  if (title != null)
                    _SectionTitle(title)
                  else
                    const SizedBox(height: 24),
                  _SettingsGroup(rows: rows),
                  if (hint != null && query.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(hint, style: AppHealthStyle.small),
                    ),
                ],
              if (showDelete) ...[
                const SizedBox(height: 24),
                const Center(child: AccountDeletionButton()),
              ],
              if (query.isEmpty)
                FutureBuilder<String?>(
                  future: _appVersion,
                  builder: (context, snapshot) => switch (snapshot.data) {
                    final version? when version.isNotEmpty => Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Text(
                        l.settingsAppVersion(version),
                        style: AppHealthStyle.small,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    _ => const SizedBox.shrink(),
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

String _devicePath(String id) => '/me/devices/${Uri.encodeComponent(id)}';

String _knownDeviceValue(String? value) =>
    value == null || value.trim().isEmpty ? '—' : value;

String _searchText(String value) => value
    .toLowerCase()
    .replaceAll(RegExp('[áàâãä]'), 'a')
    .replaceAll(RegExp('[éêë]'), 'e')
    .replaceAll(RegExp('[íï]'), 'i')
    .replaceAll(RegExp('[óôõö]'), 'o')
    .replaceAll(RegExp('[úü]'), 'u')
    .replaceAll('ç', 'c');

String? _wristLabel(BuildContext context, String? side) => switch (side) {
  'left' => context.l10n.settingsWristLeft,
  'right' => context.l10n.settingsWristRight,
  _ => null,
};

class BandWristPage extends StatefulWidget {
  const BandWristPage({required this.device, this.initial, super.key});
  final DeviceSnapshot device;
  final String? initial;

  @override
  State<BandWristPage> createState() => _BandWristPageState();
}

class _BandWristPageState extends State<BandWristPage> {
  final _client = ApiClient.configured();
  bool _saving = false;
  late String? _side = widget.initial;
  late bool _loading = _side == null;

  @override
  void initState() {
    super.initState();
    if (_loading) _load();
  }

  Future<void> _load() async {
    try {
      final data = await _client.request('GET', _devicePath(widget.device.id));
      if (mounted) _side = data['wristSide'] as String?;
    } catch (_) {
      // The user can still choose a side and retry the save.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  Future<void> _save() async {
    final side = _side;
    final token = AuthScope.of(context).accessToken;
    if (_saving || token == null || side == null) return;
    setState(() => _saving = true);
    try {
      await _client.request(
        'PUT',
        '${_devicePath(widget.device.id)}/wrist',
        expectedAccessToken: token,
        body: {'wristSide': side},
      );
      if (mounted) Navigator.pop(context, side);
    } catch (_) {
      if (mounted) AppNotice.error(context, context.l10n.homeUnavailable);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      PopScope(canPop: !_saving, child: _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final l = context.l10n;
    return AppReferencePage(
      title: l.settingsWrist,
      body: (inset) => ListView(
        padding: EdgeInsets.fromLTRB(16, inset + 18, 16, 24),
        children: [
          _SectionTitle(l.settingsWristQuestion),
          _SettingsGroup(
            rows: [
              for (final side in ['left', 'right'])
                _SettingsRow(
                  icon: Icons.watch_outlined,
                  title: _wristLabel(context, side)!,
                  trailing: Icon(
                    _side == side ? Icons.check_circle : Icons.circle_outlined,
                    size: 20,
                  ),
                  onTap: _saving || _loading
                      ? null
                      : () => setState(() => _side = side),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(l.settingsWristNote, style: AppHealthStyle.small),
        ],
      ),
      footer: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: AppButton(
          expanded: true,
          label: l.goalSaveChanges,
          loading: _saving || _loading,
          onPressed: _side == null || _saving ? null : _save,
        ),
      ),
    );
  }
}

class BandVibrationPage extends StatelessWidget {
  const BandVibrationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final version = DeviceScope.maybeOf(context)?.device?.firmwareVersion;
    return AppReferencePage(
      title: l.settingsVibration,
      body: (inset) => ListView(
        padding: EdgeInsets.fromLTRB(16, inset + 20, 16, 24),
        children: [
          AppNotice(
            kind: AppNoticeKind.info,
            title: l.settingsUnavailable,
            message: l.settingsVibrationUnavailable,
          ),
          if (version != null && version.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                '${l.settingsBandVersion} · $version',
                style: AppHealthStyle.small,
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 34, 16, 8),
    child: Text(title, style: AppHealthStyle.small),
  );
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.rows});
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => AppGradientCard(
    padding: EdgeInsets.zero,
    borderRadius: BorderRadius.circular(20),
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x0bffffff), Color(0x04ffffff)],
    ),
    child: Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i != 0)
            const Divider(
              height: 1,
              color: Color(0x14ffffff),
              indent: 16,
              endIndent: 16,
            ),
          rows[i],
        ],
      ],
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    this.icon,
    required this.title,
    this.value,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.danger = false,
  });
  final IconData? icon;
  final String title;
  final String? value;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTypography.listItem.copyWith(
                      fontFamily: AppFontFamilies.urbanist,
                      fontSize: 15,
                      color: danger
                          ? AppColors.menuExit
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle case final text?)
                    Text(text, style: AppHealthStyle.small),
                ],
              ),
            ),
            if (value case final value? when value.isNotEmpty) ...[
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: AppHealthStyle.rowValue,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
            if (trailing != null)
              trailing!
            else if (onTap != null)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.chevron_right,
                  size: 17,
                  color: AppColors.menuChevron,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _SettingsSwitch extends StatelessWidget {
  const _SettingsSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Switch(
    value: value,
    onChanged: onChanged,
    activeThumbColor: AppColors.textPrimary,
    activeTrackColor: const Color(0x38ffffff),
    trackOutlineColor: const WidgetStatePropertyAll(Color(0x59ffffff)),
  );
}
