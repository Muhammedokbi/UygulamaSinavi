part of 'tarif_kutusu.dart';

Widget brand(double size) => ClipRRect(
  borderRadius: rad(size * .29),
  child: Image.asset(
    'assets/tarif_kutusu/images/tarifkutusu.webp',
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
  /// Spor hesabının kimliği; misafirde boş. Her hesabın tarif profilleri ayrıdır.
  final String owner;
  final SporBaglantisi? spor;
  const Household(
    this.book,
    this.prefs, {
    this.active = true,
    this.owner = '',
    this.spor,
    super.key,
  });
  static _HouseholdState? _of(BuildContext c) =>
      c.findAncestorStateOfType<_HouseholdState>();
  @override
  State<Household> createState() => _HouseholdState();
}

class _HouseholdState extends State<Household> {
  String get owner => widget.owner;
  String get selected =>
      owner.isEmpty ? 'tarifkutusu.current' : 'tarifkutusu.current.$owner';
  String get main => owner.isEmpty ? AppStore.primary : owner;
  AppStore load(String id) =>
      AppStore(widget.prefs, profileId: id, spor: widget.spor);
  late AppStore store;

  /// Ekrandaki defter; Kamera bölümü dolabı bunun üzerinden değiştirir.
  static _HouseholdState? acik;
  List<String> get ids => [
    main,
    ...(widget.prefs
        .getKeys()
        .where((k) => k.startsWith('tarifkutusu.user.'))
        .map((k) => k.split('.').last)
        // Hesaplara ait ek profiller "hesap-zaman" biçimindedir.
        .where(
          (id) => owner.isEmpty
              ? RegExp(r'^\d+$').hasMatch(id)
              : id.startsWith('$owner-'),
        )
        .toList()
      ..sort()),
  ];
  @override
  void initState() {
    super.initState();
    final key = widget.prefs.getString(selected);
    store = load(key != null && ids.contains(key) ? key : main);
    acik = this;
  }

  void choose(BuildContext c) {
    final users = {
      for (final id in ids)
        id: id == store.profileId
            ? store
            : load(id),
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
            final stamp = '${DateTime.now().microsecondsSinceEpoch}';
            final newUser = load(owner.isEmpty ? stamp : '$owner-$stamp');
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
    setState(() => store = load(id));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previous.dispose();
    });
  }

  @override
  void dispose() {
    if (acik == this) acik = null;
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
