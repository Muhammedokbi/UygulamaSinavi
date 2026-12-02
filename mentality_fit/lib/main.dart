import 'package:material_ui/material_ui.dart';

import 'data/store.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.load();
  store.pushWidget();
  runApp(MentalityFitApp(store: store));
}

class MentalityFitApp extends StatelessWidget {
  final AppStore store;
  const MentalityFitApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: 'MENTALITY FIT',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: ListenableBuilder(
          listenable: store,
          builder: (_, _) => store.onboarded ? const HomeShell() : const OnboardingScreen(),
        ),
      ),
    );
  }
}
