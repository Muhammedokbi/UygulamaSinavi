import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'ai_program_tab.dart';
import 'food_scan_tab.dart';
import 'game_tab.dart';
import 'meal_tab.dart';
import 'profile_tab.dart';
import 'workout_tab.dart';

/// Alt menü, soldan sağa: Medya ve Liste (girilmez), Kamera, Yemek, Sen,
/// AI Program, Oyun, Antrenman.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _Tab {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool locked;
  const _Tab(this.icon, this.activeIcon, this.label, {this.locked = false});
}

const _tabs = [
  _Tab(Icons.groups_outlined, Icons.groups_rounded, 'Medya ve Liste', locked: true),
  _Tab(Icons.photo_camera_outlined, Icons.photo_camera_rounded, 'Kamera', locked: true),
  _Tab(Icons.restaurant_outlined, Icons.restaurant_rounded, 'Yemek'),
  _Tab(Icons.person_outline_rounded, Icons.person_rounded, 'Sen'),
  _Tab(Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'AI Program', locked: true),
  _Tab(Icons.sports_esports_outlined, Icons.sports_esports_rounded, 'Oyun', locked: true),
  _Tab(Icons.fitness_center_outlined, Icons.fitness_center_rounded, 'Antrenman'),
];

class _HomeShellState extends State<HomeShell> {
  int _index = 6; // açılışta Antrenman

  static const _media = 0;
  static const _meal = 2;

  void _go(int i) {
    if (i != _media) return setState(() => _index = i);
    // Bu bölüme girilmez, yalnızca ne geleceği anlatılır.
    showFutureSheet(context, icon: Icons.groups_rounded, title: 'Medya ve Liste', items: const [
      (Icons.emoji_events_rounded, 'Toplanan puanlara göre başarı listesi'),
      (Icons.monitor_weight_rounded, 'Verilen kiloların listesi'),
      (Icons.photo_library_rounded, 'Gelişimin paylaşıldığı sosyal medya alanı'),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final meal = _index == _meal;
    // Yemek sekmesi klavyeyi kendisi yönetir; o sırada alt menü gizlenir.
    final typing = meal && MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      resizeToAvoidBottomInset: !meal,
      body: IndexedStack(index: _index, children: [
        const SizedBox.shrink(),
        const FoodScanTab(),
        MealTab(active: meal),
        const ProfileTab(),
        const AiProgramTab(),
        const GameTab(),
        WorkoutTab(onOpenMeals: () => _go(_meal)),
      ]),
      bottomNavigationBar: typing ? null : _NavBar(
        index: _index,
        onTap: _go,
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _NavBar({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: MFColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(6, 8, 6, bottom + 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: i == 3
                  ? _CenterItem(tab: _tabs[i], selected: index == i, onTap: () => onTap(i))
                  : _Item(tab: _tabs[i], selected: index == i, onTap: () => onTap(i)),
            ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;
  const _Item({required this.tab, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final color = selected ? MFColors.text : MFColors.textSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.locked ? '${tab.label}, gelecekte gelecek' : tab.label,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: SizedBox(
          height: 58,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                    color: selected ? MFColors.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(14)),
                child: Icon(selected ? tab.activeIcon : tab.icon,
                    color: selected ? MFColors.onAccent : color, size: 24),
              ),
              if (tab.locked)
                Positioned(
                  right: 0,
                  top: -4,
                  child: CircleAvatar(
                    radius: 7,
                    backgroundColor: MFColors.bg,
                    child: Icon(Icons.lock_rounded, size: 9, color: MFColors.textSoft),
                  ),
                ),
            ]),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(tab.label,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 11,
                      color: color,
                      fontWeight: selected ? FontWeight.w900 : FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _CenterItem extends StatelessWidget {
  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;
  const _CenterItem({required this.tab, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: GestureDetector(
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: MFColors.accent,
              shape: BoxShape.circle,
              border: Border.all(color: selected ? MFColors.text : MFColors.bg, width: selected ? 3 : 4),
            ),
            child: StoreScope.of(context).photo == null
                ? Icon(tab.activeIcon, color: MFColors.onAccent, size: 28)
                : const Avatar(size: 54),
          ),
          const SizedBox(height: 2),
          Text(tab.label,
              style: TextStyle(
                  fontSize: 11,
                  color: selected ? MFColors.text : MFColors.textSoft,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w600)),
        ]),
      ),
    );
  }
}
