import 'package:flutter/material.dart';

import '../../core/auth/auth_scope.dart';
import '../../core/network/api_client.dart';
import '../../design_system/components/app_reference_page.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_locale_controller.dart';
import '../../l10n/app_localizations_context.dart';
import '../../l10n/language_picker_sheet.dart';
import '../auth/presentation/legal_document_page.dart';
import '../device/application/device_scope.dart';
import '../device/domain/device_models.dart';
import '../device/presentation/pages/device_management_page.dart';
import '../membership/presentation/pages/subscription_page.dart';
import 'account_email_page.dart';

class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({super.key});

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  String? _deviceId;
  Future<String?>? _wrist;
  bool _checkingFaceId = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final device = DeviceScope.maybeOf(context)?.device;
    if (_deviceId != device?.id) {
      _deviceId = device?.id;
      _wrist = device == null || DeviceScope.of(context).isDemo
          ? null
          : _readWrist(device.id);
    }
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
      setState(() => _wrist = Future.value(saved));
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final device = DeviceScope.maybeOf(context)?.device;
    final auth = AuthScope.maybeOf(context);
    // Only a live connection has a meaningful battery reading.
    final bandBattery = device != null && device.connected
        ? device.batteryPercent
        : null;
    final locale = AppLocaleScope.maybeOf(context);
    final paired = device != null;
    return AppReferencePage(
      title: l.settings,
      body: (inset) => ListView(
        padding: EdgeInsets.fromLTRB(16, inset + 14, 16, 30),
        children: [
          AppGradientCard(
            onTap: DeviceScope.maybeOf(context) == null
                ? null
                : () => _open<void>(const DeviceManagementPage()),
            child: Row(
              children: [
                Image.asset(
                  'assets/images/device-band.png',
                  width: 44,
                  height: 54,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        paired ? device.modelName : l.settingsBandNone,
                        style: AppTypography.listItem,
                      ),
                      if (paired)
                        Row(
                          children: [
                            Icon(
                              Icons.circle,
                              size: 6,
                              color: device.connected
                                  ? AppColors.success
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                device.connected
                                    ? l.settingsBandConnected
                                    : l.settingsBandDisconnected,
                                style: AppHealthStyle.small,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (bandBattery != null)
                  Text('$bandBattery%', style: AppHealthStyle.body),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.menuChevron,
                  size: 18,
                ),
              ],
            ),
          ),
          _SectionTitle(l.settingsBand),
          _SettingsGroup(
            rows: [
              FutureBuilder<String?>(
                future: _wrist,
                builder: (_, snapshot) => _SettingsRow(
                  icon: Icons.watch_outlined,
                  title: l.settingsWrist,
                  value: _wristLabel(context, snapshot.data),
                  onTap: () => paired && DeviceScope.of(context).isDemo == false
                      ? _chooseWrist(device, snapshot.data)
                      : AppNotice.show(
                          context,
                          kind: AppNoticeKind.info,
                          message: paired
                              ? l.settingsUnavailable
                              : l.settingsBandPairFirst,
                        ),
                ),
              ),
              _SettingsRow(
                icon: Icons.vibration,
                title: l.settingsVibration,
                onTap: () => _open<void>(const BandVibrationPage()),
              ),
            ],
          ),
          _SectionTitle(l.account),
          _SettingsGroup(
            rows: [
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
                value: auth?.faceId.platformSupported == true
                    ? null
                    : l.settingsUnavailable,
                trailing: auth?.faceId.platformSupported == true
                    ? Switch(
                        value: auth!.faceIdEnabled,
                        onChanged: _checkingFaceId || !auth.isAuthenticated
                            ? null
                            : _toggleFaceId,
                      )
                    : null,
                onTap: auth?.faceId.platformSupported == true
                    ? null
                    : () => AppNotice.show(
                        context,
                        kind: AppNoticeKind.info,
                        message: l.settingsFaceIdUnavailable,
                      ),
              ),
              _SettingsRow(
                icon: Icons.workspace_premium_outlined,
                title: l.goalSubscription,
                onTap: () => _open<void>(const SubscriptionPage()),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _SettingsGroup(
            rows: [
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
          ),
        ],
      ),
    );
  }
}

String _devicePath(String id) => '/me/devices/${Uri.encodeComponent(id)}';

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
  Widget build(BuildContext context) {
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
    padding: const EdgeInsets.fromLTRB(14, 28, 14, 8),
    child: Text(title, style: AppHealthStyle.body),
  );
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.rows});
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => AppGradientCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i != 0)
            const Divider(
              height: 1,
              color: AppColors.divider,
              indent: 14,
              endIndent: 14,
            ),
          rows[i],
        ],
      ],
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.value,
    this.trailing,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 53),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: AppTypography.listItem)),
            if (value case final value? when value.isNotEmpty)
              Flexible(
                child: Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: AppHealthStyle.small,
                  textAlign: TextAlign.end,
                ),
              ),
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
