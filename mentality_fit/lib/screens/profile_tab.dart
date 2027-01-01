import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../spor_seti/spor_seti_ekrani.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'auth_screen.dart';
import 'get_to_know.dart';
import 'guide.dart';
import 'today_card.dart' show askWeight;
import 'widget_gallery.dart';
import 'workout_reminder.dart';
import 'workout_tab.dart' show fmtKg;

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    if (store.body == null || _editing) {
      return GetToKnowForm(
        initial: store.body,
        fallbackName: store.profile.name,
        fallbackGoal: store.profile.goal,
        onCancel: store.body == null ? null : () => setState(() => _editing = false),
        onSaved: (b) async {
          await store.saveBody(b);
          if (mounted) setState(() => _editing = false);
        },
      );
    }
    return _ProfileView(store: store, onEdit: () => setState(() => _editing = true));
  }
}

class _ProfileView extends StatelessWidget {
  final AppStore store;
  final VoidCallback onEdit;
  const _ProfileView({required this.store, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final p = store.profile;
    final body = store.body!;
    final top = MediaQuery.paddingOf(context).top;
    return ListView(padding: EdgeInsets.fromLTRB(20, top + 16, 20, 28), children: [
      Row(children: [
        Semantics(
          button: true,
          label: store.photo == null ? 'Profil fotoğrafı ekle' : 'Profil fotoğrafını değiştir',
          child: GestureDetector(
            onTap: () => changePhoto(context),
            child: Stack(clipBehavior: Clip.none, children: [
              const Avatar(size: 84),
              Positioned(
                right: -4,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      color: MFColors.text,
                      shape: BoxShape.circle,
                      border: Border.all(color: MFColors.bg, width: 2)),
                  child: Icon(Icons.photo_camera_rounded, size: 16, color: MFColors.bg),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, style: MFText.title),
            const SizedBox(height: 2),
            Text('${body.heightCm} cm, ${fmtKg(body.weightKg)} kg, ${body.age} yaş',
                style: MFText.muted),
          ]),
        ),
        IconButton(
          tooltip: MFColors.dark ? 'Açık temaya geç' : 'Karanlık temaya geç',
          onPressed: () => store.setDark(!MFColors.dark),
          icon: Icon(MFColors.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: MFColors.text),
        ),
        IconButton(
          tooltip: 'Bilgilerimi düzenle',
          onPressed: onEdit,
          icon: Icon(Icons.edit_rounded, color: MFColors.text),
        ),
      ]),
      const SizedBox(height: 22),
      CoachPlanView(body: body, gun: store.bugununPlani!),
      const SizedBox(height: 22),
      const SporSetiKarti(),
      const SizedBox(height: 22),
      _AccountCard(store: store),
      const SizedBox(height: 22),
      MFCard(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(children: [
          _Stat(value: '${store.streak}', label: 'gün seri'),
          const _VDivider(),
          _Stat(value: '${store.level}', label: 'seviye'),
          const _VDivider(),
          _Stat(value: '${store.sets.length}', label: 'set'),
          const _VDivider(),
          _Stat(value: _ton(store.totalVolume), label: 'kaldırılan'),
        ]),
      ),
      const SizedBox(height: 26),
      Text('Rozetler', style: MFText.heading),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: .78,
        children: [
          _Badge('İlk set', Icons.star_rounded, store.sets.isNotEmpty),
          _Badge('3 gün seri', Icons.local_fire_department_rounded, store.streak >= 3),
          _Badge('Seviye 5', Icons.military_tech_rounded, store.level >= 5),
          _Badge('100 set', Icons.emoji_events_rounded, store.sets.length >= 100),
        ],
      ),
      const SizedBox(height: 26),
      MFCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          SwitchListTile(
            secondary: Icon(MFColors.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                color: MFColors.bright),
            title: const Text('Karanlık tema', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(MFColors.dark ? 'Siyah zemin açık.' : 'Krem zemin açık.'),
            activeTrackColor: MFColors.accent,
            activeThumbColor: MFColors.onAccent,
            value: MFColors.dark,
            onChanged: store.setDark,
          ),
          Divider(height: 1, color: MFColors.line),
          ListTile(
            leading: const Icon(Icons.notifications_active_rounded, color: MFColors.bright),
            title: const Text('Antrenman bildirimi', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(store.workoutReminder == null
                ? 'Kapalı. Açınca her gün "Hadi antrenmana" der.'
                : 'Her gün ${saat(store.workoutReminder!)}. O gün set girdiysen gelmez.'),
            onTap: () => askWorkoutReminder(context),
            trailing: Switch(
              value: store.workoutReminder != null,
              activeTrackColor: MFColors.accent,
              activeThumbColor: MFColors.onAccent,
              onChanged: (on) =>
                  on ? askWorkoutReminder(context) : store.setWorkoutReminder(null),
            ),
          ),
          if (store.workoutReminder != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(72, 0, 16, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    'Saatinde gelmezse telefonun Ayarlar > Uygulamalar > MENTALITY FIT > Pil '
                    'bölümünde "Kısıtlanmamış" seçili olsun.',
                    style: MFText.muted),
                TextButton.icon(
                  onPressed: () => tryWorkoutReminder(context),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: const Icon(Icons.notifications_active_rounded, size: 20),
                  label: const Text('Bildirimi şimdi dene'),
                ),
              ]),
            ),
          Divider(height: 1, color: MFColors.line),
          ListTile(
            leading: const Icon(Icons.widgets_rounded, color: MFColors.bright),
            title: const Text('Widget\'lar ve su hatırlatıcısı',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Bugünün listesi, ejderha, takvim, su, seri ve daha fazlası ana ekranda.'),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const WidgetGallery())),
          ),
          Divider(height: 1, color: MFColors.line),
          ListTile(
            leading: const Icon(Icons.monitor_weight_rounded, color: MFColors.bright),
            title:
                const Text('Bugünkü kiloyu gir', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(store.weightChange == 0
                ? 'Kilo değişimi buradan izlenir.'
                : 'Başlangıçtan beri ${store.weightChange > 0 ? '+' : '−'}'
                    '${fmtKg(store.weightChange.abs())} kg'),
            onTap: () => askWeight(context),
          ),
          Divider(height: 1, color: MFColors.line),
          ListTile(
            leading: const Icon(Icons.school_rounded, color: MFColors.bright),
            title: const Text('Öğreticiler', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Bir bölümün nasıl kullanıldığına bak.'),
            onTap: () async {
              final section = await askOption(context, title: 'Hangi bölüm?', options: [
                for (final MapEntry(:key, :value) in guides.entries) (value.first.$1, key, key),
              ]);
              if (section != null && context.mounted) await showGuide(context, section);
            },
          ),
          Divider(height: 1, color: MFColors.line),
          ListTile(
            leading: Icon(Icons.replay_rounded, color: MFColors.text),
            title: const Text('Tanıtımı tekrar göster',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Bölümlerin öğreticileri de yeniden açılır.'),
            onTap: store.resetOnboarding,
          ),
          if (!store.isGuest) ...[
            Divider(height: 1, color: MFColors.line),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: MFColors.textSoft),
              title: Text('Çıkış yap',
                  style: TextStyle(fontWeight: FontWeight.w700, color: MFColors.textSoft)),
              onTap: () => _confirmSignOut(context, store),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 16),
      const Center(child: DemoBadge()),
    ]);
  }

  static String _ton(double kg) =>
      kg >= 1000 ? '${(kg / 1000).toStringAsFixed(1)} t' : '${kg.toStringAsFixed(0)} kg';

  Future<void> _confirmSignOut(BuildContext context, AppStore store) async {
    final ok = await confirm(context,
        title: 'Çıkış yapılsın mı?',
        text: 'Kayıtların bu telefonda kalır, aynı hesapla girince geri gelir.',
        action: 'Çıkış yap');
    if (ok) await store.signOut();
  }
}

class _AccountCard extends StatelessWidget {
  final AppStore store;
  const _AccountCard({required this.store});
  @override
  Widget build(BuildContext context) {
    final a = store.account;
    if (a != null) {
      return MFCard(
        child: Row(children: [
          const Icon(Icons.verified_user_rounded, color: MFColors.bright, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${a.username} hesabı açık',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              Text('Tüm kayıtlar bu telefonda saklanıyor.', style: MFText.muted),
            ]),
          ),
        ]),
      );
    }
    return MFCard(
      color: MFColors.surface,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Hesapsız kullanım',
            style: TextStyle(color: MFColors.text, fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text('Kayıtlar bu telefonda duruyor. Hesap açınca hepsi hesaba taşınır.',
            style: MFText.muted.copyWith(color: MFColors.textSoft)),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const AuthScreen())),
          child: const Text('Hesap aç ya da giriş yap'),
        ),
      ]),
    );
  }
}

class _VDivider extends StatelessWidget {
  const _VDivider();
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 36, color: MFColors.line);
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        FittedBox(
          child: Text(value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5)),
        ),
        Text(label, style: MFText.small),
      ]),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool earned;
  const _Badge(this.label, this.icon, this.earned);
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: earned ? MFColors.accent : MFColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(icon, size: 32, color: earned ? MFColors.onAccent : MFColors.line),
        ),
      ),
      const SizedBox(height: 6),
      Text(label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: earned ? MFColors.text : MFColors.textSoft)),
    ]);
  }
}
