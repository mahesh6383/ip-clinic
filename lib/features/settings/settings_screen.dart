import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/egress/egress_gate.dart';
import '../../core/llm/llm_engine.dart';
import '../../core/llm/model_manifest.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _modelPathCtrl;

  @override
  void initState() {
    super.initState();
    _modelPathCtrl = TextEditingController(
      text: widget.controller.store.savedModelPath ??
          '/sdcard/Download/gemma-4-E2B-it.litertlm',
    );
  }

  @override
  void dispose() {
    _modelPathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final log = ctrl.egressGate.log;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Privacy mode', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...PrivacyMode.values.map(
                  (mode) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      ctrl.egressGate.mode == mode
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                    ),
                    title: Text(mode.label),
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
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('On-device model tier', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...ModelCatalog.all.map(
                  (spec) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      ctrl.selectedModelSpec.id == spec.id
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                    ),
                    title: Text('${spec.name} • ${spec.formattedSize} (${spec.tier.label})'),
                    subtitle: Text(spec.limitationsNote),
                    onTap: () {
                      setState(() {
                        ctrl.selectedModelSpec = spec;
                        _modelPathCtrl.text = '/sdcard/Download/${spec.fileName}';
                      });
                    },
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<LlmBackend>(
                  initialValue: ctrl.selectedBackend,
                  decoration: const InputDecoration(
                    labelText: 'Hardware backend',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: LlmBackend.auto, child: Text('Auto (GPU preferred)')),
                    DropdownMenuItem(value: LlmBackend.gpu, child: Text('GPU')),
                    DropdownMenuItem(value: LlmBackend.cpu, child: Text('CPU')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => ctrl.selectedBackend = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _modelPathCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Local .litertlm file path',
                    helperText: 'Loaded via .fromFile() only — never bypasses EgressGate.',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Text(ctrl.modelLoadStatus, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: ctrl.isModelLoading
                          ? null
                          : () => ctrl.loadLocalLiteRtModel(_modelPathCtrl.text),
                      icon: const Icon(Icons.memory),
                      label: const Text('Load local model'),
                    ),
                    OutlinedButton.icon(
                      onPressed: ctrl.usePreviewEngine,
                      icon: const Icon(Icons.science_outlined),
                      label: const Text('Use simulated preview'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ExpansionTile(
            title: Text('EgressGate network log (${log.length})'),
            subtitle: const Text('Every allowed and blocked request attempt'),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: log.isEmpty
                ? [const Text('No network attempts recorded. Local only sends nothing.')]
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
          color: Colors.red.withValues(alpha: 0.08),
          child: ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text('Delete everything'),
            subtitle: const Text('Removes saved ideas, stage outputs, logs, and local state.'),
            trailing: OutlinedButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete all local data?'),
                    content: const Text(
                      'This permanently removes all saved ideas, analysis results, Academy progress, and egress logs.',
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
