import 'package:material_ui/material_ui.dart';

import 'app/app_controller.dart';
import 'core/egress/egress_gate.dart';
import 'core/storage/app_store.dart';
import 'features/academy/academy_screen.dart';
import 'features/intake/intake_screen.dart';
import 'features/onboarding/model_setup_panel.dart';
import 'features/pipeline/pipeline_screen.dart';
import 'features/report/report_screen.dart';
import 'features/settings/settings_screen.dart';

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
            colorSchemeSeed: const Color(0xFF0F766E),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorSchemeSeed: const Color(0xFF0F766E),
            brightness: Brightness.dark,
            useMaterial3: true,
          ),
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
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: cs.primaryContainer,
                      foregroundColor: cs.primary,
                      child: const Icon(Icons.shield_outlined, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'IP Clinic',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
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
                    color: cs.primaryContainer.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your idea stays inside your device sandbox',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      SizedBox(height: 6),
                      Text(
                        '• Local only (default): zero network requests.\n'
                        '• Search mode: only short keywords & DOIs leave to check OpenAlex & Crossref.\n'
                        '• One-tap model download below is strictly confirmed and logged through EgressGate.',
                        style: TextStyle(height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Choose your local AI model',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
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
    final mode = widget.controller.egressGate.mode;
    final modeColor = switch (mode) {
      PrivacyMode.localOnly => Colors.green,
      PrivacyMode.search => Colors.blue,
      PrivacyMode.cloudAssist => Colors.orange,
    };

    final screens = [
      IntakeScreen(
        controller: widget.controller,
        onStartAnalysis: () => setState(() => _tab = 1),
      ),
      PipelineScreen(controller: widget.controller),
      ReportScreen(controller: widget.controller),
      AcademyScreen(controller: widget.controller),
      SettingsScreen(controller: widget.controller),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('IP Clinic', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: Icon(Icons.shield_outlined, size: 16, color: modeColor),
              label: Text(mode.label),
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
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.lightbulb_outline), label: 'Idea'),
          NavigationDestination(icon: Icon(Icons.account_tree_outlined), label: 'Build'),
          NavigationDestination(icon: Icon(Icons.description_outlined), label: 'Report'),
          NavigationDestination(icon: Icon(Icons.school_outlined), label: 'Academy'),
          NavigationDestination(icon: Icon(Icons.shield_outlined), label: 'Privacy'),
        ],
      ),
    );
  }
}
