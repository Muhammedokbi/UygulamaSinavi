import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'ai_program_tab.dart';
import 'food_scan_tab.dart';
import 'meal_tab.dart';
import 'profile_tab.dart';
import 'workout_tab.dart';

/// Alt menü. Sekmeler sağdan sola numaralı:
/// 1 Antrenman (en sağ), 2 AI Program, 3 Profil (orta), 4 Yemek, 5 Kamera (en sol).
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
  _Tab(Icons.photo_camera_outlined, Icons.photo_camera_rounded, 'Kamera', locked: true),
  _Tab(Icons.restaurant_outlined, Icons.restaurant_rounded, 'Yemek'),
  _Tab(Icons.person_outline_rounded, Icons.person_rounded, 'Sen'),
  _Tab(Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'AI Program', locked: true),
  _Tab(Icons.fitness_center_outlined, Icons.fitness_center_rounded, 'Antrenman'),
];

class _HomeShellState extends State<HomeShell> {
  int _index = 4; // açılışta Antrenman

  static const _meal = 1;

  @override
  Widget build(BuildContext context) {
    final meal = _index == _meal;
    // Yemek sekmesi klavyeyi kendisi yönetir; o sırada alt menü gizlenir.
    final typing = meal && MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      resizeToAvoidBottomInset: !meal,
      body: IndexedStack(index: _index, children: [
        const FoodScanTab(),
        MealTab(active: meal),
        const ProfileTab(),
        const AiProgramTab(),
        const WorkoutTab(),
      ]),
      bottomNavigationBar: typing ? null : _NavBar(
        index: _index,
        onTap: (i) => setState(() => _index = i),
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
      decoration: const BoxDecoration(
        color: MFColors.paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(6, 8, 6, bottom + 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: i == 2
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
    final color = selected ? MFColors.blaze : MFColors.inkSoft;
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
              Icon(selected ? tab.activeIcon : tab.icon, color: color, size: 26),
              if (tab.locked)
                const Positioned(
                  right: -7,
                  top: -4,
                  child: CircleAvatar(
                    radius: 7,
                    backgroundColor: MFColors.cream,
                    child: Icon(Icons.lock_rounded, size: 9, color: MFColors.inkSoft),
                  ),
                ),
            ]),
            const SizedBox(height: 4),
            Text(tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w600)),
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
              color: selected ? MFColors.blaze : MFColors.ink,
              shape: BoxShape.circle,
              border: Border.all(color: MFColors.cream, width: 4),
            ),
            child: Icon(tab.activeIcon, color: MFColors.paper, size: 28),
          ),
          const SizedBox(height: 2),
          Text(tab.label,
              style: TextStyle(
                  fontSize: 11,
                  color: selected ? MFColors.blaze : MFColors.inkSoft,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w600)),
        ]),
      ),
    );
  }
}
