part of 'tarif_kutusu.dart';

Widget brand(double size) => ClipRRect(
  borderRadius: rad(size * .29),
  child: Image.asset(
    'assets/tarif_kutusu/images/tarifkutusu.jpg',
    width: size,
    height: size,
    excludeFromSemantics: true,
  ),
);
const avatarLabels = [
  'Tencere',
  'Domates',
  'Çorba',
  'Pusula',
  'Önlük',
  'Mantar',
];
Widget avatarArt(int i, double size) => switch (i) {
  0 => brand(size),
  5 => glyph('Mushroom', color: muted, size: size * .85),
  _ => sealArt(const ['Pot', 'Tomato', 'Pot', 'Compass', 'Apron'][i], size),
};

class Household extends StatefulWidget {
  final Book book;
  final SharedPreferences prefs;
  final bool active;
  const Household(this.book, this.prefs, {this.active = true, super.key});
  static _HouseholdState? _of(BuildContext c) =>
      c.findAncestorStateOfType<_HouseholdState>();
  @override
  State<Household> createState() => _HouseholdState();
}

class _HouseholdState extends State<Household> {
  static const selected = 'tarifkutusu.current';
  late AppStore store;
  List<String> get ids => [
    AppStore.primary,
    ...(widget.prefs
        .getKeys()
        .where((k) => k.startsWith('tarifkutusu.user.'))
        .map((k) => k.split('.').last)
        .toList()
      ..sort()),
  ];
  @override
  void initState() {
    super.initState();
    final key = widget.prefs.getString(selected);
    store = AppStore(
      widget.prefs,
      profileId: key != null && ids.contains(key) ? key : AppStore.primary,
    );
  }

  void choose(BuildContext c) {
    final users = {
      for (final id in ids)
        id: id == store.profileId
            ? store
            : AppStore(widget.prefs, profileId: id),
    };
    sheet(
      c,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Kim pişiriyor?', style: serif(32)),
          gap(8),
          Text(
            'Her profilin kendi tarif defteri var. Zamanlayıcılar cihazdaki tüm profillerde görünür.',
            style: body(14, muted),
          ),
          gap(16),
          for (final entry in users.entries) ...[
            Press(
              panel(
                Row(
                  children: [
                    avatarArt(entry.value.avatar, 42),
                    gap(13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(entry.value.name, style: body(17)),
                          Text(
                            '${entry.value.favorites.length} favori · ${entry.value.badges.length} rozet',
                            style: body(13, muted),
                          ),
                        ],
                      ),
                    ),
                    if (entry.key == store.profileId)
                      Icon(
                        CupertinoIcons.check_mark_circled_solid,
                        color: tone(c),
                      ),
                  ],
                ),
              ),
              () {
                Navigator.pop(c);
                if (entry.key != store.profileId) switchUser(entry.key);
              },
            ),
            gap(10),
          ],
          action(c, 'Yeni profil', () {
            Navigator.pop(c);
            final newUser = AppStore(
              widget.prefs,
              profileId: DateTime.now().microsecondsSinceEpoch.toString(),
            );
            open(c, Welcome(widget.book, newUser, creating: true));
          }, icon: CupertinoIcons.person_add),
        ],
      ),
    );
  }

  Future<void> switchUser(String id) async {
    final previous = store;
    await previous.flush();
    if (!mounted || !ids.contains(id)) return;
    if (!await widget.prefs.setString(selected, id)) return;
    if (!mounted) return;
    setState(() => store = AppStore(widget.prefs, profileId: id));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previous.dispose();
    });
  }

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) =>
      TarifApp(
        key: ValueKey(store.profileId),
        book: widget.book,
        store: store,
        active: widget.active,
      );
}
