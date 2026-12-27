import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/app_controller.dart';
import '../../core/egress/egress_gate.dart';
import '../../core/guardrails/guardrails.dart';
import '../intake/idea_models.dart';
import 'stage_definitions.dart';

class PipelineScreen extends StatefulWidget {
  const PipelineScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<PipelineScreen> createState() => _PipelineScreenState();
}

class _PipelineScreenState extends State<PipelineScreen> {
  final TextEditingController _keywordsCtrl = TextEditingController();
  final Map<String, TextEditingController> _adaptiveCtrls = {};

  @override
  void dispose() {
    _keywordsCtrl.dispose();
    for (final c in _adaptiveCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmAndSearchOpenAlex() async {
    final ctrl = widget.controller;
    if (_keywordsCtrl.text.trim().isEmpty) {
      _keywordsCtrl.text = ctrl.extractKeywordsForPatentLinks().join(' ');
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm keywords leaving device'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Only these short keywords will be sent to OpenAlex (via EgressGate). '
              'Your idea description, title, and notes stay strictly inside your device sandbox.',
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _keywordsCtrl,
              decoration: const InputDecoration(
                labelText: 'Edit keywords before sending',
                border: OutlineInputBorder(),
              ),
            ),
            if (ctrl.egressGate.mode == PrivacyMode.localOnly) ...[
              const SizedBox(height: 8),
              const Text(
                'Note: Approving will switch the app to Search mode (keywords & DOIs only).',
                style: TextStyle(fontSize: 12, color: Colors.orange),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.search),
            label: const Text('Send keywords'),
          ),
        ],
      ),
    );

    if (ok == true) {
      if (ctrl.egressGate.mode == PrivacyMode.localOnly) {
        await ctrl.setPrivacyMode(PrivacyMode.search);
      }
      await ctrl.runLiteratureSearch(
        keywords: _keywordsCtrl.text.trim(),
        userConfirmed: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final cs = Theme.of(context).colorScheme;
    final doneCount = ctrl.stageResults.values
        .where((r) => r.status == StageStatus.done)
        .length;
    final progress = doneCount / kPipelineStages.length;
    final clarifyDone = ctrl.stageResults['clarify']?.status == StageStatus.done;
    final adaptiveQs = ctrl.adaptiveFollowUpQuestions;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Studio header card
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ctrl.idea.workingTitle.isEmpty
                            ? 'Guided IP Pipeline'
                            : ctrl.idea.workingTitle,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    Chip(
                      label: Text('$doneCount / ${kPipelineStages.length}'),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(value: progress, minHeight: 7),
                ),
                const SizedBox(height: 10),
                Text(
                  '${ctrl.isRealModelLoaded ? "On-device AI" : "Preview mode"} • ${ctrl.selectedModelSpec.name}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: ctrl.isRunningAll ? null : ctrl.runAllStages,
                      icon: ctrl.isRunningAll
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.play_arrow),
                      label: Text(ctrl.isRunningAll ? 'Running pipeline...' : 'Run full pipeline'),
                    ),
                    OutlinedButton.icon(
                      onPressed: ctrl.isSearchingPapers ? null : _confirmAndSearchOpenAlex,
                      icon: const Icon(Icons.travel_explore),
                      label: const Text('Fetch real papers'),
                    ),
                  ],
                ),
                if (ctrl.researchStatus != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    ctrl.researchStatus!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Adaptive follow-up questions surfaced dynamically after Clarify
        if (clarifyDone && adaptiveQs.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: cs.secondaryContainer.withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: cs.secondary.withValues(alpha: 0.3)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.question_answer_outlined, color: cs.secondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Targeted follow-ups (based on your idea)',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Answer what you know to sharpen the remaining stages and manuscript draft.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  for (final q in adaptiveQs) ...[
                    Builder(
                      builder: (_) {
                        final tc = _adaptiveCtrls.putIfAbsent(
                          q.id,
                          () => TextEditingController(
                            text: ctrl.idea.followUpAnswers[q.id] ?? '',
                          ),
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TextField(
                            controller: tc,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: q.prompt,
                              filled: true,
                              fillColor: cs.surface,
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (v) => ctrl.updateFollowUpAnswer(q.id, v),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],

        // Retrieved real literature card
        if (ctrl.retrievedPapers.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: cs.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.library_books_outlined, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Retrieved Literature (${ctrl.retrievedPapers.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton(
                        onPressed: ctrl.isSearchingPapers
                            ? null
                            : () => ctrl.verifyRetrievedDoisWithCrossref(userConfirmed: true),
                        child: const Text('Verify DOIs'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final p in ctrl.retrievedPapers)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            p.verifiedByCrossref ? Icons.verified : Icons.article_outlined,
                            size: 18,
                            color: p.verifiedByCrossref ? Colors.green : cs.outline,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              p.toCitationLine(),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 14),
        for (final def in kPipelineStages) ...[
          _StageCard(controller: ctrl, def: def),
          const SizedBox(height: 10),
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
    final cs = Theme.of(context).colorScheme;
    final res = controller.stageResults[def.id];
    final status = res?.status ?? StageStatus.idle;
    final statusColor = switch (status) {
      StageStatus.done => Colors.green,
      StageStatus.running => cs.primary,
      StageStatus.failed => Colors.red,
      StageStatus.idle => cs.outline,
    };

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          radius: 17,
          backgroundColor: statusColor.withValues(alpha: 0.14),
          foregroundColor: statusColor,
          child: Text('${def.number}', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        title: Text(def.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(def.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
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
            Text('Error: ${res?.error ?? 'Unknown failure'}',
                style: const TextStyle(color: Colors.red)),
          if (status == StageStatus.done && res != null) ...[
            if (res.warnings.isNotEmpty) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: res.warnings
                      .map((w) => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text('• $w', style: const TextStyle(fontSize: 12)),
                          ))
                      .toList(),
                ),
              ),
            ],
            _HumanReadableStageBody(stageId: def.id, data: res.data),
            if (def.id == 'priorart') ...[
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Search databases (deterministic links)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
              ...Guardrails.buildPatentSearchLinks(
                controller.extractKeywordsForPatentLinks(),
              ).entries.map(
                (e) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.open_in_new, size: 18),
                  title: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy, size: 18),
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
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  '${res.elapsedMs} ms • ${res.tokensPerSecond.toStringAsFixed(1)} tok/s${res.isFake ? " • preview" : ""}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                TextButton.icon(
                  onPressed: () => _inspectOrEditJson(context, res),
                  icon: const Icon(Icons.code, size: 16),
                  label: const Text('Inspect / Edit JSON'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _inspectOrEditJson(BuildContext context, StageResult res) async {
    final textCtrl = TextEditingController(
      text: const JsonEncoder.withIndent('  ').convert(res.data),
    );
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('${def.title} JSON'),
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
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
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

class _HumanReadableStageBody extends StatelessWidget {
  const _HumanReadableStageBody({required this.stageId, required this.data});
  final String stageId;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final widgets = <Widget>[];
    data.forEach((key, value) {
      if (key == 'disclaimer') return;
      final label = key
          .replaceAll('_', ' ')
          .replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m.group(0)!.toUpperCase());

      if (key == 'section_3_checklist' && value is List) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        );
        for (final entry in value.whereType<Map>()) {
          final status = (entry['status'] ?? 'unclear').toString();
          final color = switch (status) {
            'unlikely' => Colors.green,
            'possible' => Colors.orange,
            _ => Colors.blueGrey,
          };
          widgets.add(
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: color.withValues(alpha: 0.09),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${entry['clause']}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text('${entry['label']}: ${entry['reason']}',
                      style: const TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
          );
        }
        return;
      }

      if (value is String && value.trim().isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 13, height: 1.35)),
              ],
            ),
          ),
        );
      } else if (value is List && value.isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 4),
                ...value.map((item) {
                  final text = item is Map
                      ? item.entries.map((e) => '${e.key}: ${e.value}').join(' • ')
                      : item.toString();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•  '),
                        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      }
    });

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: widgets);
  }
}
