import 'package:flutter/material.dart';
import '../../../design_system/design_system.dart';
import 'community_style.dart';

Future<bool> editGroupInfo(
  BuildContext context, {
  required String name,
  required String description,
  required bool rename,
  required Future<void> Function(String, String) save,
  bool activity = false,
}) async {
  final title = TextEditingController(text: name);
  final about = TextEditingController(text: description);
  bool busy = false, failed = false;
  String t(String pt, String en, String zh) =>
      switch (Localizations.localeOf(context).languageCode) {
        'zh' => zh,
        'en' => en,
        _ => pt,
      };
  try {
    return await AppFrostedModalSheet.show<bool>(
          context,
          waitForExit: true,
          surfaceTint: const Color(0xf5161b21),
          builder: (c) => StatefulBuilder(
            builder: (c, refresh) {
              final valid =
                  title.text.trim().isNotEmpty &&
                  (title.text.trim() != name ||
                      about.text.trim() != description);
              InputDecoration decoration(String label) => InputDecoration(
                labelText: label,
                labelStyle: const TextStyle(color: CommunityStyle.text72),
                counterStyle: const TextStyle(color: CommunityStyle.text50),
                filled: true,
                fillColor: CommunityStyle.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              );
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      activity
                          ? t('Editar atividade', 'Edit activity', '编辑活动')
                          : t('Editar grupo', 'Edit group', '编辑群资料'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Urbanist',
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (rename)
                      TextField(
                        key: const Key('edit-group-name'),
                        controller: title,
                        enabled: !busy,
                        maxLength: activity ? 160 : 120,
                        style: const TextStyle(color: Colors.white),
                        decoration: decoration(
                          activity
                              ? t('Título', 'Title', '活动名称')
                              : t('Nome do grupo', 'Group name', '群名'),
                        ),
                        onChanged: (_) => refresh(() {}),
                      ),
                    TextField(
                      key: const Key('edit-group-description'),
                      controller: about,
                      enabled: !busy,
                      minLines: 3,
                      maxLines: 5,
                      maxLength: activity ? 1000 : 500,
                      style: const TextStyle(color: Colors.white),
                      decoration: decoration(
                        t(
                          'Descrição',
                          'Description',
                          activity ? '活动简介' : '群简介',
                        ),
                      ),
                      onChanged: (_) => refresh(() {}),
                    ),
                    if (failed)
                      Text(
                        t(
                          'Não foi possível salvar. Confira suas permissões e tente novamente.',
                          'Could not save. Check permissions and try again.',
                          '保存失败，请检查权限后重试',
                        ),
                        style: const TextStyle(color: Color(0xffff9488)),
                      ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const Key('save-group-info'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: !valid || busy
                          ? null
                          : () async {
                              refresh(() {
                                busy = true;
                                failed = false;
                              });
                              try {
                                await save(
                                  title.text.trim(),
                                  about.text.trim(),
                                );
                                if (c.mounted &&
                                    ModalRoute.of(c)?.isCurrent == true) {
                                  Navigator.pop(c, true);
                                }
                              } catch (_) {
                                if (c.mounted) {
                                  refresh(() {
                                    busy = false;
                                    failed = true;
                                  });
                                }
                              }
                            },
                      child: Text(busy ? '…' : t('Salvar', 'Save', '保存')),
                    ),
                  ],
                ),
              );
            },
          ),
        ) ??
        false;
  } finally {
    title.dispose();
    about.dispose();
  }
}

Future<bool> confirmGroupChange(
  BuildContext context,
  String title,
  String detail,
  String action,
) async {
  return await AppFrostedModalSheet.show<bool>(
        context,
        waitForExit: true,
        surfaceTint: const Color(0xf5161b21),
        builder: (c) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 21,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 15,
                  height: 1.4,
                  color: CommunityStyle.text72,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('confirm-group-action'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                ),
                onPressed: () => Navigator.pop(c, true),
                child: Text(action),
              ),
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(
                  MaterialLocalizations.of(c).cancelButtonLabel,
                  style: const TextStyle(color: CommunityStyle.text72),
                ),
              ),
            ],
          ),
        ),
      ) ??
      false;
}
