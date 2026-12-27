import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/egress/egress_gate.dart';
import '../onboarding/model_setup_panel.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final ctrl = controller;
    final cs = Theme.of(context).colorScheme;
    final log = ctrl.egressGate.log;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'On-Device Model Setup',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Download once into the app sandbox. All idea text stays on your phone and is never sent online.',
                ),
                const SizedBox(height: 12),
                ModelSetupPanel(controller: ctrl),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: ctrl.usePreviewEngine,
                  icon: const Icon(Icons.science_outlined),
                  label: const Text('Switch to simulated preview'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Privacy Sandbox Mode',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                ...PrivacyMode.values.map(
                  (mode) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      ctrl.egressGate.mode == mode
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: ctrl.egressGate.mode == mode ? cs.primary : cs.outline,
                    ),
                    title: Text(mode.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(mode.description),
                    onTap: () => ctrl.setPrivacyMode(mode),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: ExpansionTile(
            title: Text('EgressGate Network Audit Log (${log.length})'),
            subtitle: const Text('Every allowed and blocked outbound attempt'),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: log.isEmpty
                ? [const Text('Zero network attempts recorded.')]
                : log
                    .map(
                      (e) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          e.allowed ? Icons.check_circle_outline : Icons.block,
                          color: e.allowed ? Colors.green : Colors.orange,
                        ),
                        title: Text('${e.purpose.name} • ${e.mode.label}'),
                        subtitle: Text('${e.reason}\n${e.uri}'),
                        isThreeLine: true,
                      ),
                    )
                    .toList(),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          color: cs.errorContainer.withValues(alpha: 0.25),
          child: ListTile(
            leading: Icon(Icons.delete_forever, color: cs.error),
            title: const Text('Delete everything'),
            subtitle: const Text('Removes saved ideas, reports, downloaded models, and logs.'),
            trailing: OutlinedButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete all local data?'),
                    content: const Text(
                      'This permanently removes all saved ideas, analysis results, downloaded models, Academy progress, and egress logs.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Delete everything'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await ctrl.deleteEverything();
                }
              },
              child: const Text('Delete'),
            ),
          ),
        ),
      ],
    );
  }
}
