import 'package:material_ui/material_ui.dart';

import 'data/store.dart';
import 'screens/auth_screen.dart';
import 'screens/get_to_know.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding.dart';
import 'theme.dart';
import 'widgets/avatar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await loadExerciseCatalog();
  await store.load();
  store.pushWidget();
  recoverPhoto(store);
  // Widget'tan eklenen su, uygulamaya dönünce kayda geçer; gün değiştiyse ekran yenilenir.
  AppLifecycleListener(onResume: () async {
    await store.pullWater();
    store.refresh();
  });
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
        builder: (_, child) => AnnotatedRegion(value: MFColors.overlay, child: child!),
        home: ListenableBuilder(
          listenable: store,
          // Tanıtım, giriş, bilgi formu, sonra uygulama.
          builder: (_, _) => !store.onboarded
              ? const OnboardingScreen()
              : !store.signedIn
                  ? const AuthScreen()
                  : store.body == null
                      ? Scaffold(
                          body: GetToKnowForm(
                            key: ValueKey(store.ownerId),
                            fallbackName: store.profile.name,
                            fallbackGoal: store.profile.goal,
                            onSaved: store.saveBody,
                          ),
                        )
                      : const HomeShell(),
        ),
      ),
    );
  }
}
