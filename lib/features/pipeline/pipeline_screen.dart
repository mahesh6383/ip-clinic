import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/app_controller.dart';
import '../../core/guardrails/guardrails.dart';
import '../intake/idea_models.dart';
import 'stage_definitions.dart';

class PipelineScreen extends StatelessWidget {
  const PipelineScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final ctrl = controller;
    final doneCount = ctrl.stageResults.values
        .where((r) => r.status == StageStatus.done)
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Idea Insight Pipeline ($doneCount / ${kPipelineStages.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Engine: ${ctrl.llmEngine.engineName} • Model: ${ctrl.selectedModelSpec.name} (${ctrl.selectedModelSpec.tier.label})',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  ctrl.modelLoadStatus,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (ctrl.isUsingLightTierForHeavyStage) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Light model tier selected: best for extraction, summaries, and rewording. Deeper stages (Section 3, review) may be incomplete.',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: ctrl.isRunningAll ? null : ctrl.runAllStages,
                  icon: ctrl.isRunningAll
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.playlist_play),
                  label: Text(ctrl.isRunningAll ? 'Running...' : 'Run all 8 stages'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final def in kPipelineStages) ...[
          _StageCard(controller: ctrl, def: def),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({required this.controller, required this.def});
  final AppController controller;
  final StageDefinition def;

  @override
  Widget build(BuildContext context) {
    final res = controller.stageResults[def.id];
    final status = res?.status ?? StageStatus.idle;
    final statusColor = switch (status) {
      StageStatus.done => Colors.green,
      StageStatus.running => Colors.blue,
      StageStatus.failed => Colors.red,
      StageStatus.idle => Colors.grey,
    };

    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.15),
          foregroundColor: statusColor,
          child: Text('${def.number}'),
        ),
        title: Text(def.title),
        subtitle: Text('${def.summary}\nRuns: ${def.runsNote}'),
        trailing: FilledButton.tonal(
          onPressed: status == StageStatus.running
              ? null
              : () => controller.runStage(def),
          child: Text(status == StageStatus.done ? 'Re-run' : 'Run'),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (status == StageStatus.running)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(),
            ),
          if (status == StageStatus.failed)
            Text(
              'Error: ${res?.error ?? 'Unknown failure'}',
              style: const TextStyle(color: Colors.red),
            ),
          if (status == StageStatus.done && res != null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Chip(label: Text('${res.elapsedMs} ms')),
                Chip(
                  label: Text('${res.tokensPerSecond.toStringAsFixed(1)} tok/s'),
                ),
                if (res.retried) const Chip(label: Text('Retried once')),
                if (res.isFake) const Chip(label: Text('Simulated preview')),
                if (res.editedByUser) const Chip(label: Text('Edited')),
              ],
            ),
            if (res.warnings.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...res.warnings.map(
                (w) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $w', style: TextStyle(color: Colors.orange.shade800)),
                ),
              ),
            ],
            if (def.id == 'priorart') ...[
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Deterministic patent search links:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              ...Guardrails.buildPatentSearchLinks(
                controller.extractKeywordsForPatentLinks(),
              ).entries.map(
                (e) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(e.key),
                  subtitle: Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy, size: 18),
                    tooltip: 'Copy link',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: e.value));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Copied ${e.key} link')),
                      );
                    },
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                const JsonEncoder.withIndent('  ').convert(res.data),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => _editJsonDialog(context, res),
                icon: const Icon(Icons.edit),
                label: const Text('Edit JSON'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _editJsonDialog(BuildContext context, StageResult res) async {
    final textCtrl = TextEditingController(
      text: const JsonEncoder.withIndent('  ').convert(res.data),
    );
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Edit ${def.title} output'),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: textCtrl,
                  maxLines: 14,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final decoded = jsonDecode(textCtrl.text);
                  if (decoded is! Map<String, dynamic>) {
                    setState(() => error = 'Must be a JSON object.');
                    return;
                  }
                  await controller.updateStageJson(def.id, decoded);
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setState(() => error = 'Invalid JSON: $e');
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    textCtrl.dispose();
  }
}
