part of 'tarif_kutusu.dart';

class Preferences extends StatelessWidget {
  final AppStore s;
  const Preferences(this.s, {super.key});
  @override
  Widget build(BuildContext c) {
    Widget option(String label, bool value, ValueChanged<bool> onChange) {
      void save(bool v) {
        onChange(v);
        s.save();
        HapticFeedback.selectionClick();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Press(
                Container(
                  alignment: Alignment.centerLeft,
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Text(label, style: body(16)),
                ),
                () => save(!value),
              ),
            ),
            gap(16),
            CupertinoSwitch(
              value: value,
              activeTrackColor: tone(c),
              onChanged: save,
            ),
          ],
        ),
      );
    }

    return ListenableBuilder(
      listenable: s,
      builder: (c, _) => page('Tercihlerim', [
        heading('Görünüm ve hareket'),
        panel(
          Column(
            children: [
              option('Koyu görünüm', s.dark, (v) => s.dark = v),
              Divider(color: line),
              option('Sallayarak tarif seç', s.shake, (v) => s.shake = v),
            ],
          ),
        ),
        heading('Tarif önerileri'),
        Text(
          'Keşfet’te önce bu tarifleri görürsün. Mutfağım’da öneriler bu seçimlerle sınırlanır.',
          style: body(15, muted),
        ),
        gap(18),
        panel(
          Column(
            children: [
              option(
                'Yalnızca vejetaryen tarifler',
                s.vegetarian,
                (v) => s.vegetarian = v,
              ),
              Divider(height: 1, color: line),
              option(
                'Yalnızca 30 dakikanın altındakiler',
                s.quick,
                (v) => s.quick = v,
              ),
            ],
          ),
        ),
        heading('Pişirme ekranı'),
        panel(
          option(
            'Adım metnini büyük göster',
            s.largeText,
            (v) => s.largeText = v,
          ),
        ),
        gap(16),
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              eyebrow('ÖNİZLEME'),
              gap(10),
              Text(
                'Soğanı zeytinyağında yumuşat. Domatesi ekle ve 5 dakika pişir.',
                style: body(
                  s.largeText ? 22 : 17,
                  ink,
                  FontWeight.w400,
                ).copyWith(height: 1.58),
              ),
            ],
          ),
          color: wash(tone(c), .07),
        ),
      ]),
    );
  }
}

class Profile extends StatefulWidget {
  final Book b;
  final AppStore s;
  const Profile(this.b, this.s, {super.key});
  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  int section = 0;
  AppStore get s => widget.s;
  Widget identity(String name, String seal) {
    final col = palette[sealNames.indexOf(seal).clamp(0, 3)];
    return AnimatedContainer(
      duration: pace(context),
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        borderRadius: rad(29),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [col, Color.lerp(col, const Color(0xff141a24), .6)!],
        ),
        boxShadow: shadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.badges.contains(s.titleKey) &&
                          badgeKeys.contains(s.titleKey)
                      ? titles[badgeKeys.indexOf(s.titleKey)]
                      : 'AŞÇI DEFTERİ',
                  style: body(14, Colors.white, FontWeight.w700),
                ),
                gap(23),
                Text(name, style: serif(34, color: Colors.white)),
                gap(5),
                Text(
                  '${s.badges.length} rozet  ·  ${s.tried.length} tarif denendi',
                  style: body(13, Colors.white),
                ),
              ],
            ),
          ),
          gap(10),
          avatarArt(s.avatar, 67),
        ],
      ),
    );
  }

  void edit() {
    var name = s.name, seal = s.seal;
    sheet(
      context,
      StatefulBuilder(
        builder: (c, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            identity(name.trim().isEmpty ? 'Aşçı' : name.trim(), seal),
            gap(20),
            TextFormField(
              initialValue: name,
              maxLength: 32,
              decoration: const InputDecoration(labelText: 'Görünen ad'),
              onChanged: (v) => set(() => name = v),
            ),
            gap(8),
            Text('Vurgu rengi', style: body(17)),
            gap(14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (int i = 0; i < 4; i++)
                  choice(
                    c,
                    sealLabels[i],
                    sealNames[i] == seal,
                    () => set(() => seal = sealNames[i]),
                    leading: sealArt(sealNames[i], 23),
                  ),
              ],
            ),
            gap(24),
            action(
              c,
              'Kartı kaydet',
              name.trim().isEmpty
                  ? null
                  : () {
                      s.name = name.trim();
                      s.seal = seal;
                      s.save();
                      Navigator.pop(c);
                    },
            ),
          ],
        ),
      ),
    );
  }

  Widget stamp(int i) {
    final earned = s.badges.contains(badgeKeys[i]);
    final total = badgeGoals[i];
    final progress = earned ? total : s.progress(i).clamp(0, total);
    Widget medal(double size) {
      final tint = (_night ? nightPalette : palette)[i % 4];
      const icons = [
        CupertinoIcons.flame,
        CupertinoIcons.compass,
        CupertinoIcons.heart_fill,
        CupertinoIcons.flag_fill,
        CupertinoIcons.square_favorites,
        CupertinoIcons.cube_box,
        CupertinoIcons.pencil,
        CupertinoIcons.tray_full,
        CupertinoIcons.hand_raised,
        CupertinoIcons.book,
        CupertinoIcons.calendar,
        CupertinoIcons.pencil_circle,
        CupertinoIcons.star_fill,
        CupertinoIcons.heart_circle,
        CupertinoIcons.sun_max,
        CupertinoIcons.rosette,
      ];
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: wash(tint, .12),
          border: Border.all(color: tint, width: 1.5),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [tint, Color.lerp(tint, snow, .25)!],
            ),
          ),
          child: Icon(icons[i], color: snow, size: size * .45),
        ),
      );
    }

    return Press(
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: eyebrow('N° ${(i + 1).toString().padLeft(2, '0')}'),
                ),
                const Spacer(),
                Icon(
                  earned
                      ? CupertinoIcons.checkmark_seal_fill
                      : CupertinoIcons.lock,
                  size: 19,
                  color: tone(context),
                ),
              ],
            ),
            gap(15),
            Transform.rotate(
              angle: i.isEven ? -.13 : .11,
              child: Opacity(opacity: earned ? 1 : .35, child: medal(80)),
            ),
            gap(14),
            Text(badgeTitles[i], style: serif(21), textAlign: TextAlign.center),
            gap(5),
            Text(
              earned
                  ? (s.titleKey == badgeKeys[i] ? 'Profilinde' : 'Kazanıldı')
                  : '$progress / $total',
              textAlign: TextAlign.center,
              style: body(13, muted),
            ),
          ],
        ),
        pad: 14,
        radius: 20,
      ),
      () => sheet(
        context,
        Column(
          children: [
            medal(110),
            gap(15),
            Text(badgeTitles[i], style: serif(32)),
            gap(10),
            Text(badgeDescriptions[i], style: body(17)),
            gap(12),
            Text('Ödül · ${titles[i]} unvanı', style: body(15, muted)),
            gap(16),
            if (earned) ...[
              action(
                context,
                s.titleKey == badgeKeys[i]
                    ? 'Unvanı kaldır'
                    : 'Profilimde kullan',
                () {
                  s.titleKey = s.titleKey == badgeKeys[i] ? '' : badgeKeys[i];
                  s.save();
                  Navigator.pop(context);
                },
              ),
              gap(16),
            ],
            bar(context, progress / total),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: s,
    builder: (c, _) {
      final list = widget.b.recipes
          .where((r) => (section == 2 ? s.favorites : s.tried).contains(r.id))
          .toList();
      return page('Profilim', [
        identity(s.name, s.seal),
        if (Household._of(c) != null) ...[
          gap(12),
          action(
            c,
            'Profil değiştir veya ekle',
            () => Household._of(c)!.choose(c),
            icon: CupertinoIcons.person_2,
            soft: true,
          ),
        ],

        gap(14),
        action(
          c,
          'Soframı kişiselleştir',
          () => open(c, Welcome(widget.b, s, editing: true)),
          icon: CupertinoIcons.paintbrush,
          soft: true,
        ),
        gap(14),
        action(
          c,
          'Takvim ve koleksiyonlar',
          () => open(c, Notebook(widget.b, s)),
          icon: CupertinoIcons.book,
          soft: true,
        ),
        gap(18),
        action(
          c,
          'Kartımı düzenle',
          edit,
          icon: CupertinoIcons.pencil,
          soft: true,
        ),
        gap(12),
        action(
          c,
          'Tercihlerim',
          () => open(c, Preferences(s)),
          icon: CupertinoIcons.slider_horizontal_3,
          soft: true,
        ),
        gap(14),
        action(
          c,
          'Ödüllerim',
          () => open(c, Rewards(s)),
          icon: CupertinoIcons.gift,
        ),
        gap(28),
        for (int i = 0; i < 4; i += 2) ...[
          Row(
            children: [
              for (int j = i; j < i + 2; j++) ...[
                if (j != i) gap(12),
                Expanded(
                  child: choice(
                    c,
                    ['Rozetler', 'Görevler', 'Favoriler', 'Denenenler'][j],
                    section == j,
                    () => setState(() => section = j),
                    leading: Icon(
                      [
                        CupertinoIcons.rosette,
                        CupertinoIcons.flag,
                        CupertinoIcons.heart,
                        CupertinoIcons.checkmark_circle,
                      ][j],
                      size: 19,
                      color: section == j ? snow : muted,
                    ),
                  ),
                ),
              ],
            ],
          ),
          gap(12),
        ],
        gap(13),
        if (section == 0) ...[
          Text(
            '${s.badges.length} / ${badgeKeys.length} rozet kazanıldı',
            style: body(14, muted),
          ),
          gap(14),
          Text(
            'Bir rozete dokunarak kazandığın unvanı aşçı kartında kullan.',
            style: body(14, muted),
          ),
          gap(16),
          LayoutBuilder(
            builder: (c, box) {
              final single =
                  box.maxWidth < 295 ||
                  MediaQuery.textScalerOf(c).scale(14) > 19;
              return Wrap(
                runSpacing: 14,
                spacing: 14,
                children: [
                  for (int i = 0; i < badgeKeys.length; i++)
                    SizedBox(
                      width: single ? box.maxWidth : (box.maxWidth - 14) / 2,
                      child: stamp(i),
                    ),
                ],
              );
            },
          ),
        ],
        if (section == 1) ...[
          Text(
            '${s.tasks.length} / 2 görev tamamlandı',
            style: body(14, muted),
          ),
          gap(14),
          for (final i in [0, 1]) ...[
            panel(
              Row(
                children: [
                  Icon(
                    s.tasks.contains(
                          i == 0 ? 'pantry-basics' : 'cook-from-pantry',
                        )
                        ? CupertinoIcons.check_mark_circled_solid
                        : CupertinoIcons.circle,
                    color: tone(c),
                  ),
                  gap(13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          i == 0 ? 'Mutfağı hazırla' : 'Elindekilerle pişir',
                          style: body(17),
                        ),
                        gap(4),
                        Text(
                          i == 0 ? 'Mutfağım’da aynı anda 3 malzeme seç.' : 'Tam eşleşen bir tarif aç ve denediğini işaretle.',
                          style: body(14, muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            gap(12),
          ],
        ],
        if (section >= 2) ...[
          if (list.isEmpty)
            panel(
              Text(
                section == 2
                    ? 'Tariflerde kalbe dokunarak favorilerini buraya ekle.'
                    : 'Tamamladığın tarifler burada görünecek.',
                style: body(15, muted),
              ),
            ),
          for (final r in list) ...[
            rowRecipe(
              r,
              () => open(c, Detail(widget.b, s, r, null)),
              '${r.minutes} dk · ${s.edit(r).servings} porsiyon',
            ),
            gap(12),
          ],
        ],
        if (s.saveError != null) Text(s.saveError!),
      ]);
    },
  );
}
