import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/store.dart' show StoreScope;
import '../kopru/spor_yemek.dart';
import '../tarif_kutusu/models.dart';
import '../tarif_kutusu/tarif_kutusu.dart';

/// Yemek sekmesi: Tarif Kutusu (tarifler, dolap, pişirme, karşılaştırma).
/// Tarifler, sekme ilk kez açıldığında yüklenir.
class MealTab extends StatefulWidget {
  final bool active;
  const MealTab({super.key, required this.active});
  @override
  State<MealTab> createState() => _MealTabState();
}

class _MealTabState extends State<MealTab> {
  Future<(Book, SharedPreferences)>? _data;

  static Future<(Book, SharedPreferences)> _load() async =>
      (await Book.load(), await SharedPreferences.getInstance());

  void _activate() {
    _data ??= _load();
    DeviceInput.setActive(true);
  }

  @override
  void initState() {
    super.initState();
    if (widget.active) _activate();
  }

  @override
  void didUpdateWidget(MealTab old) {
    super.didUpdateWidget(old);
    if (widget.active == old.active) return;
    if (widget.active) {
      _activate();
    } else {
      // Durdurma, pişirme ekranında setState çağırabildiği için kare sonrasına kalır.
      WidgetsBinding.instance.addPostFrameCallback((_) => DeviceInput.setActive(false));
    }
  }

  @override
  void dispose() {
    if (widget.active) DeviceInput.setActive(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_data == null) return const SizedBox.shrink();
    final store = StoreScope.of(context);
    final owner = store.ownerId;
    return TickerMode(
      enabled: widget.active,
      child: FutureBuilder(
        future: _data,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => _data = _load()),
                child: const Text('Tarifler açılamadı. Tekrar dene'),
              ),
            );
          }
          final data = snap.data;
          if (data == null) return const Center(child: CircularProgressIndicator());
          return Household(
            data.$1,
            data.$2,
            key: ValueKey(owner),
            active: widget.active,
            owner: owner,
            spor: SporYemekKoprusu(store),
          );
        },
      ),
    );
  }
}
