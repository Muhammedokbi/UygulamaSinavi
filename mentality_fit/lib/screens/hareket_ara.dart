import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart' show foldTr;
import '../koc/oneri.dart' show hareketBul;
import '../theme.dart';
import '../widgets/exercise_animation.dart';

/// Evdeki ve salondaki bütün hareketlerde arama. Adıyla bulunamayan yazı,
/// hareketin tarifi sayılır ve en yakınları gösterilir.
Future<Exercise?> hareketAra(BuildContext context) => showModalBottomSheet<Exercise>(
      context: context,
      backgroundColor: MFColors.bg,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _HareketAra(),
    );

class _HareketAra extends StatefulWidget {
  const _HareketAra();
  @override
  State<_HareketAra> createState() => _HareketAraState();
}

class _HareketAraState extends State<_HareketAra> {
  final _yazi = TextEditingController();

  @override
  void dispose() {
    _yazi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kelimeler = foldTr(_yazi.text).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    var liste = [
      for (final e in exerciseCatalog)
        if (kelimeler.every(foldTr('${e.name} ${e.kind} ${e.muscle} ${e.equipment}').contains)) e
    ];
    final anlatim = liste.isEmpty;
    if (anlatim) {
      final ev = StoreScope.of(context).body?.trainsAtHome ?? true;
      liste = [for (final (e, _) in hareketBul(_yazi.text, ev: ev, adet: 6)) e];
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: .95,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _yazi,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Adını yaz ya da hareketi anlat',
                prefixIcon: Icon(Icons.search_rounded, color: MFColors.textSoft),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Text(
                !anlatim
                    ? '${liste.length} hareket'
                    : liste.isEmpty
                        ? 'Buna uyan hareket bulamadım. Hangi bölgeyi çalıştırdığını ya da nasıl yapıldığını yaz.'
                        : 'Anlattığına en yakın hareketler',
                style: MFText.muted),
          ),
          Expanded(
            child: ListView.builder(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              itemCount: liste.length,
              itemExtent: 76,
              itemBuilder: (_, i) {
                final e = liste[i];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  leading: Container(
                    width: 56,
                    height: 56,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        color: MFColors.tile, borderRadius: BorderRadius.circular(14)),
                    child: ExerciseAnimation(exerciseId: e.id, playing: false),
                  ),
                  title: Text(e.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${e.muscle}, ${e.home ? 'evde' : 'salonda'}', style: MFText.muted),
                  onTap: () => Navigator.pop(context, e),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
