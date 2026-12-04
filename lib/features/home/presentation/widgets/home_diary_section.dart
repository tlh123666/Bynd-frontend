import 'package:flutter/material.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../diary/data/demo_diary_repository.dart';
import '../../../diary/data/remote_diary_repository.dart';
import '../../../diary/domain/diary_models.dart';
import '../../../diary/presentation/diary_quick_questions.dart';
import '../../application/home_controller.dart';
import '../pages/home_diary_page.dart';
import 'home_account_guard.dart';
import 'home_section_header.dart';

class HomeDiarySection extends StatefulWidget {
  const HomeDiarySection({
    required this.controller,
    required this.date,
    this.config,
    super.key,
  });

  final HomeController controller;
  final DateTime date;
  final AppConfig? config;

  @override
  State<HomeDiarySection> createState() => _HomeDiarySectionState();
}

class _HomeDiarySectionState extends State<HomeDiarySection> {
  late final DiaryRepository _repository = widget.controller.demoData
      ? DemoDiaryRepository(clock: () => widget.controller.now)
      : RemoteDiaryRepository(
          ApiClient.configured(config: widget.config),
          session: AuthSession.instance,
        );
  int _revision = 0;
  bool _saving = false;

  @override
  void didUpdateWidget(covariant HomeDiarySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date != widget.date) _saving = false;
  }

  Future<void> _openDiary() async {
    if (_saving) return;
    final controller = widget.controller;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => HomeAccountGuard(
          controller: controller,
          child: HomeDiaryPage(controller: controller),
        ),
      ),
    );
    if (mounted) setState(() => _revision++);
  }

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      HomeSectionHeader(
        title: context.l10n.diaryUiYourDiary,
        iconAsset: 'assets/icons/site/home-diary-title.svg',
        onViewAll: _openDiary,
      ),
      DiaryQuickQuestions(
        key: ValueKey((widget.date, _revision)),
        repository: _repository,
        date: widget.date,
        homeLayout: true,
        keyPrefix: 'home-diary',
        onBusyChanged: (busy) => _saving = busy,
        onOpenDiary: _openDiary,
        questions: const [
          ('tela', 'Usou o celular na cama?', 'Did you use your phone in bed?'),
          (
            'alc',
            'Bebeu álcool ontem à noite?',
            'Did you drink alcohol last night?',
          ),
          ('ler', 'Leu antes de dormir?', 'Did you read before bed?'),
        ],
      ),
    ],
  );
}
