import 'package:material_ui/material_ui.dart';

import 'app/app_controller.dart';
import 'core/egress/egress_gate.dart';
import 'core/storage/app_store.dart';
import 'features/academy/academy_screen.dart';
import 'features/intake/intake_screen.dart';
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
            colorSchemeSeed: Colors.teal,
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorSchemeSeed: Colors.teal,
            brightness: Brightness.dark,
            useMaterial3: true,
          ),
          home: _HomeShell(controller: controller),
        );
      },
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
        title: const Text('IP Clinic'),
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
          NavigationDestination(icon: Icon(Icons.edit_note), label: 'Intake'),
          NavigationDestination(icon: Icon(Icons.account_tree_outlined), label: 'Analyze'),
          NavigationDestination(icon: Icon(Icons.description_outlined), label: 'Report'),
          NavigationDestination(icon: Icon(Icons.school_outlined), label: 'Academy'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
    );
  }
}
