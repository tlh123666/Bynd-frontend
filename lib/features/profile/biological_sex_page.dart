import '../../design_system/components/app_reference_background.dart';
import 'profile_reference_icon.dart';
import 'package:flutter/material.dart';
import '../../design_system/design_system.dart';
import 'profile_edit_widgets.dart';

class BiologicalSexPage extends StatefulWidget {
  const BiologicalSexPage({super.key, required this.selected, this.onChanged});
  final String? selected;

  final Future<void> Function(String)? onChanged;
  @override
  State<BiologicalSexPage> createState() => _BiologicalSexPageState();
}

class _BiologicalSexPageState extends State<BiologicalSexPage> {
  late String? selected = widget.selected;
  bool saving = false;
  Future<void> choose(String value) async {
    if (saving || value == selected) return;
    setState(() => saving = true);
    try {
      await widget.onChanged?.call(value);
      if (mounted) setState(() => selected = value);
    } catch (error) {
      if (mounted) AppNotice.error(context, error.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      backgroundColor: profileBg,
      body: AppReferenceBackground(
        child: SafeArea(
          minimum: const EdgeInsets.only(top: 50),
          child: Column(
            children: [
              const SizedBox(height: 12),
              ProfileReferenceHeader(
                title: 'Sexo biol\u00f3gico',
                onBack: saving ? null : () => Navigator.pop(context, selected),
                saving: saving,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 16, bottom: 8),
                      child: Text(
                        'Qual é o seu',
                        style: TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          fontSize: 13,
                          color: profileMuted,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        gradient: profileCardGradient,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          _row(context, 'Feminino', 'female'),
                          const Divider(
                            height: 0,
                            thickness: 1,
                            color: Color(0x14FFFFFF),
                          ),
                          _row(context, 'Masculino', 'male'),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        'A BYND usa o sexo biológico nas contas de calorias e de VO₂ máx. e nas suas faixas do normal. Com Feminino, o Perfil mostra a Saúde da mulher.',
                        style: TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          fontSize: 13,
                          height: 1.45,
                          color: profileMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _row(BuildContext context, String label, String value) => InkWell(
    onTap: () => choose(value),
    child: SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: AppFontFamilies.urbanist,
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (selected == value)
            const SizedBox(
              width: 18,
              height: 18,
              child: ProfileReferenceGlyph('check'),
            ),
        ],
      ),
    ),
  );
}
