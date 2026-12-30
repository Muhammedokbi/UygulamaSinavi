import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/coach.dart';
import '../koc/haftalik.dart' show PlanGunu;
import 'haftalik_screen.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_animation.dart';
import 'mode_sheet.dart';
import 'onboarding.dart' show goals;

/// "Sizi biraz tanıyalım" formu: isim, boy, kilo, yaş, cinsiyet, yer, hedef.
class GetToKnowForm extends StatefulWidget {
  final BodyProfile? initial;
  final String fallbackName;
  final String fallbackGoal;
  final VoidCallback? onCancel;
  final Future<void> Function(BodyProfile) onSaved;
  const GetToKnowForm({
    super.key,
    this.initial,
    required this.fallbackName,
    required this.fallbackGoal,
    this.onCancel,
    required this.onSaved,
  });
  @override
  State<GetToKnowForm> createState() => _GetToKnowFormState();
}

class _GetToKnowFormState extends State<GetToKnowForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
      text: widget.initial?.name ?? (widget.fallbackName == 'Sporcu' ? '' : widget.fallbackName));
  late final _height = TextEditingController(text: widget.initial?.heightCm.toString() ?? '');
  late final _weight = TextEditingController(
      text: widget.initial == null ? '' : _fmt(widget.initial!.weightKg));
  late final _age = TextEditingController(text: widget.initial?.age.toString() ?? '');
  late String _sex = widget.initial?.sex ?? 'Belirtmek istemiyorum';
  late bool _home = widget.initial?.trainsAtHome ?? true;
  late String _goal = widget.initial?.goal ??
      (goals.contains(widget.fallbackGoal) ? widget.fallbackGoal : goals.first);
  bool _saving = false;

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    for (final c in [_name, _height, _weight, _age]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _range(String? v, num min, num max, String what) {
    final n = num.tryParse((v ?? '').replaceAll(',', '.'));
    if (n == null) return '$what gir';
    if (n < min || n > max) return '$min–$max arası';
    return null;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    await widget.onSaved(BodyProfile(
      name: _name.text.trim(),
      heightCm: int.parse(_height.text.trim()),
      weightKg: double.parse(_weight.text.trim().replaceAll(',', '.')),
      age: int.parse(_age.text.trim()),
      sex: _sex,
      goal: _goal,
      trainsAtHome: _home,
    ));
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    Widget chips(List<String> options, String value, ValueChanged<String> onPick) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in options)
              ChoiceChip(
                label: Text(o),
                selected: value == o,
                onSelected: (_) => onPick(o),
                showCheckmark: false,
                selectedColor: MFColors.accent,
                backgroundColor: MFColors.surface,
                side: BorderSide.none,
                labelStyle: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: value == o ? MFColors.onAccent : MFColors.text),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
          ],
        );

    return Form(
      key: _form,
      child: ListView(padding: EdgeInsets.fromLTRB(20, top + 16, 20, 28), children: [
        Row(children: [
          const DemoBadge(),
          const Spacer(),
          if (widget.onCancel != null)
            TextButton(
                onPressed: widget.onCancel,
                style: TextButton.styleFrom(foregroundColor: MFColors.textSoft),
                child: const Text('Vazgeç', style: TextStyle(fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 14),
        Text('Sizi biraz tanıyalım', style: MFText.display),
        const SizedBox(height: 10),
        Text(
            'Boyuna, kilona ve hedefine bakıp her gün sana ne yapman gerektiğini önereceğim.',
            style: MFText.muted),
        const SizedBox(height: 24),
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
              labelText: 'Adın soyadın ya da takma adın',
              helperText: 'Sana bu isimle hitap edeceğim.'),
          validator: (v) => (v ?? '').trim().isEmpty ? 'Bir isim yaz' : null,
        ),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextFormField(
              controller: _height,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Boy', suffixText: 'cm'),
              validator: (v) => _range(v, 120, 230, 'Boy'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Kilo', suffixText: 'kg'),
              validator: (v) => _range(v, 30, 250, 'Kilo'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: _age,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Yaş'),
              validator: (v) => _range(v, 12, 90, 'Yaş'),
            ),
          ),
        ]),
        const SizedBox(height: 22),
        Text('Cinsiyet', style: MFText.heading),
        const SizedBox(height: 4),
        Text('Kalori hesabını daha doğru yapmak için.', style: MFText.small),
        const SizedBox(height: 10),
        chips(const ['Kadın', 'Erkek', 'Belirtmek istemiyorum'], _sex, (v) => setState(() => _sex = v)),
        const SizedBox(height: 22),
        Text('Nerede çalışıyorsun?', style: MFText.heading),
        const SizedBox(height: 10),
        chips(const ['Evde', 'Salonda'], _home ? 'Evde' : 'Salonda',
            (v) => setState(() => _home = v == 'Evde')),
        const SizedBox(height: 22),
        Text('Hedefin', style: MFText.heading),
        const SizedBox(height: 10),
        chips(goals, _goal, (v) => setState(() => _goal = v)),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Kaydediliyor…' : 'Kaydet ve devam et'),
        ),
        const SizedBox(height: 10),
        Text('Bilgilerin sadece bu cihazda saklanır.',
            textAlign: TextAlign.center, style: MFText.small),
      ]),
    );
  }
}

/// Koçun "Bugün bunları yap" önerisi.
class CoachPlanView extends StatelessWidget {
  final BodyProfile body;
  final PlanGunu gun;
  const CoachPlanView({super.key, required this.body, required this.gun});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CoachPlan>(
      future: aiCoach.todayPlan(body, gun),
      builder: (context, snap) {
        final plan = snap.data;
        if (plan == null) {
          return MFCard(
              child: SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator(color: MFColors.bright))));
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            decoration: BoxDecoration(
                color: MFColors.accent, borderRadius: BorderRadius.circular(26)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.auto_awesome_rounded, color: MFColors.onAccent, size: 18),
                const SizedBox(width: 6),
                Text('Bugün için önerim',
                    style: TextStyle(
                        color: MFColors.onAccent.withValues(alpha: .85),
                        fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 8),
              Text(plan.headline,
                  style: MFText.title.copyWith(color: MFColors.onAccent)),
              const SizedBox(height: 8),
              Text(plan.reason,
                  style: const TextStyle(color: MFColors.onAccent, height: 1.4, fontSize: 14)),
              const SizedBox(height: 18),
              Row(children: [
                _Metric('${plan.calories}', 'kcal'),
                _Metric('${plan.proteinGrams} g', 'protein'),
                _Metric('${plan.waterLiters.toStringAsFixed(1)} L', 'su'),
                _Metric('${(plan.steps / 1000).toStringAsFixed(0)} bin', 'adım'),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          if (plan.workout.isNotEmpty) ...[
          Text('Bugün bunları yap', style: MFText.heading),
          const SizedBox(height: 10),
          MFCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (var i = 0; i < plan.workout.length; i++) ...[
                if (i > 0) Divider(height: 1, indent: 82, color: MFColors.line),
                _PlanRow(item: plan.workout[i]),
              ],
            ]),
          ),
          const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            onPressed: () => haftalikListeyiAc(context),
            icon: const Icon(Icons.event_note_rounded),
            label: const Text('Haftalık listemi aç'),
          ),
          if (plan.tips.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final t in plan.tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.check_circle_rounded, size: 18, color: MFColors.bright),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t, style: MFText.body)),
                ]),
              ),
          ],
          const SizedBox(height: 4),
          Text(
              'Öneriler genel bilgilendirme içindir; sağlık sorunun varsa önce doktoruna danış.',
              style: MFText.small),
        ]);
      },
    );
  }
}

class _Metric extends StatelessWidget {
  final String value;
  final String label;
  const _Metric(this.value, this.label);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(
            child: Text(value,
                style: const TextStyle(
                    color: MFColors.onAccent, fontSize: 19, fontWeight: FontWeight.w900)),
          ),
          Text(label,
              style: TextStyle(
                  color: MFColors.onAccent.withValues(alpha: .8),
                  fontSize: 12,
                  fontWeight: FontWeight.w700)),
        ]),
      );
}

class _PlanRow extends StatelessWidget {
  final PlanItem item;
  const _PlanRow({required this.item});
  @override
  Widget build(BuildContext context) {
    final e = exerciseById(item.exerciseId);
    return InkWell(
      onTap: () => openExercise(context, e),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          Container(
            width: 54,
            height: 54,
            padding: const EdgeInsets.all(3),
            decoration:
                BoxDecoration(color: MFColors.tile, borderRadius: BorderRadius.circular(14)),
            child: ExerciseAnimation(exerciseId: e.id, playing: false),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              Text(item.prescription, style: MFText.muted),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: MFColors.textSoft),
        ]),
      ),
    );
  }
}
