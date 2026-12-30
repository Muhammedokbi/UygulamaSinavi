import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../oyun/lobby_screen.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/avatar.dart';
import 'coach_tab.dart';
import 'food_scan_tab.dart';
import 'guide.dart';
import 'meal_tab.dart';
import 'media_list_tab.dart';
import 'profile_tab.dart';
import 'workout_reminder.dart';
import 'workout_tab.dart';

/// Alt menü, soldan sağa: Medya ve Liste, Kamera, Yemek, Sen,
/// AI Koç, Oyun, Antrenman.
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
  _Tab(Icons.groups_outlined, Icons.groups_rounded, 'Medya ve Liste'),
  _Tab(Icons.photo_camera_outlined, Icons.photo_camera_rounded, 'Kamera', locked: true),
  _Tab(Icons.restaurant_outlined, Icons.restaurant_rounded, 'Yemek'),
  _Tab(Icons.person_outline_rounded, Icons.person_rounded, 'Sen'),
  _Tab(Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'AI Koç'),
  _Tab(Icons.sports_esports_outlined, Icons.sports_esports_rounded, 'Oyun'),
  _Tab(Icons.fitness_center_outlined, Icons.fitness_center_rounded, 'Antrenman'),
];

class _HomeShellState extends State<HomeShell> {
  int _index = 6; // açılışta Antrenman

  static const _meal = 2, _coach = 4, _game = 5;

  void _go(int i) {
    setState(() => _index = i);
    showGuideOnce(context, _tabs[i].label);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _firstLook();
    });
  }

  /// İlk girişte önce öğretici, sonra bir kez antrenman bildirimi sorusu.
  Future<void> _firstLook() async {
    if (!mounted) return;
    await showGuideOnce(context, _tabs[_index].label);
    if (!mounted) return;
    final store = StoreScope.of(context);
    if (store.workoutReminderAsked) return;
    final evet = await confirm(context,
        title: 'Hadi antrenmana diyeyim mi?',
        text: 'Her gün seçtiğin saatte bildirim gönderirim. O gün set girdiysen gelmez.',
        action: 'Saat seç',
        stay: 'Şimdi değil');
    if (!mounted) return;
    if (evet) {
      await askWorkoutReminder(context);
    } else {
      await store.setWorkoutReminder(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final meal = _index == _meal;
    // Yemek sekmesi klavyeyi kendisi yönetir; o sırada alt menü gizlenir.
    final typing = meal && MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      resizeToAvoidBottomInset: !meal,
      body: IndexedStack(index: _index, children: [
        const MediaListTab(),
        const FoodScanTab(),
        MealTab(active: meal),
        const ProfileTab(),
        CoachTab(active: _index == _coach),
        LobbyScreen(active: _index == _game),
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
