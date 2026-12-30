import 'package:material_ui/material_ui.dart';

import 'app/app_controller.dart';
import 'core/egress/egress_gate.dart';
import 'core/storage/app_store.dart';
import 'features/academy/academy_screen.dart';
import 'features/comparison/feature_comparison_screen.dart';
import 'features/intake/intake_screen.dart';
import 'features/onboarding/model_setup_panel.dart';
import 'features/report/report_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/triage/protection_triage_screen.dart';
import 'features/quick_check/quick_check_screen.dart';

const Color kBrandViolet = Color(0xFF315BD6);
const Color kBrandIndigo = Color(0xFF315BD6);
const Color kBrandNavy = Color(0xFF182233);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await AppStore.open();
  final gate = EgressGate(
    initialMode: store.privacyMode,
    initialLog: store.egressLog,
    onLogChanged: (entries) => store.setEgressLog(entries),
  );
  final controller = AppController(store: store, egressGate: gate);
  await controller.initialize();
  runApp(IpClinicApp(controller: controller));
}

class IpClinicApp extends StatelessWidget {
  const IpClinicApp({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'IP Clinic',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF315BD6),
              onPrimary: Colors.white,
              secondary: Color(0xFF315BD6),
              surface: Color(0xFFFCFAF5),
              onSurface: Color(0xFF182233),
            ),
            scaffoldBackgroundColor: const Color(0xFFF5F3ED),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFFFCFAF5),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFDADAE5)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFDADAE5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFF315BD6),
                  width: 1.5,
                ),
              ),
            ),
            filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(0, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
            visualDensity: VisualDensity.standard,
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF9CB4FF),
              onPrimary: Color(0xFF101B31),
              secondary: Color(0xFF9CB4FF),
              surface: Color(0xFF182233),
              onSurface: Color(0xFFF1F2F5),
            ),
            scaffoldBackgroundColor: const Color(0xFF101721),
            filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(0, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
            visualDensity: VisualDensity.standard,
            useMaterial3: true,
          ),
          themeMode: ThemeMode.system,
          home: controller.onboardingDone
              ? _HomeShell(controller: controller)
              : _OnboardingScreen(controller: controller),
        );
      },
    );
  }
}

class _OnboardingScreen extends StatelessWidget {
  const _OnboardingScreen({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'IP Clinic',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const Text('Private On-Device IP Disclosure Studio'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your idea stays safely on this phone',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '• Local only (default): zero idea text leaves your device.\n'
                        '• Search mode: only short keywords & DOIs check OpenAlex & Crossref.\n'
                        '• One-tap model download below is logged through EgressGate.',
                        style: TextStyle(height: 1.45),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Choose your local AI model',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                ModelSetupPanel(controller: controller),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: controller.completeOnboarding,
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(
                    controller.isRealModelLoaded
                        ? 'Enter IP Clinic Studio'
                        : 'Continue to Workspace',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell({required this.controller});
  final AppController controller;

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final mode = ctrl.egressGate.mode;
    final modeColor = switch (mode) {
      PrivacyMode.localOnly => Theme.of(context).colorScheme.primary,
      PrivacyMode.search => kBrandIndigo,
      PrivacyMode.cloudAssist => Theme.of(context).colorScheme.primary,
    };

    final screens = [
      IntakeScreen(
        controller: ctrl,
        onOpenProtectionTriage: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProtectionTriageScreen(
              controller: ctrl,
              onOpenAcademy: () {
                Navigator.of(context).pop();
                setState(() => _tab = 3);
              },
            ),
          ),
        ),
        onStartAnalysis: () {
          ctrl.runQuickCheck();
          setState(() => _tab = 1);
        },
      ),
      QuickCheckScreen(
        controller: ctrl,
        onOpenTriage: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ProtectionTriageScreen(
            controller: ctrl,
            onOpenAcademy: () { Navigator.of(context).pop(); setState(() => _tab = 3); },
          )),
        ),
        onOpenReport: () => setState(() => _tab = 2),
      ),
      ReportScreen(
        controller: ctrl,
        onOpenIdea: () => setState(() => _tab = 0),
        onOpenComparison: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => FeatureComparisonScreen(controller: ctrl),
          ),
        ),
      ),
      AcademyScreen(controller: ctrl),
      SettingsScreen(controller: ctrl),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: kBrandViolet, size: 22),
            SizedBox(width: 8),
            Text('IP Clinic', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: Icon(Icons.lock_outline, size: 15, color: modeColor),
              label: Text(mode.label, style: const TextStyle(fontSize: 12)),
              onPressed: () => setState(() => _tab = 4),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: screens[_tab],
        ),
      ),
      bottomNavigationBar: NavigationBar(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFFEAE7FA),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.lightbulb_outline),
            label: 'Idea',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            label: 'Quick check',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            label: 'Report',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            label: 'Academy',
          ),
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            label: 'Privacy',
          ),
        ],
      ),
    );
  }
}
