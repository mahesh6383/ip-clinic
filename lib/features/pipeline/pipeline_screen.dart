import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/egress/egress_gate.dart';
import '../intake/idea_models.dart';
import 'stage_definitions.dart';

/// Smooth automated 8-step pipeline screen.
///
/// Mirrors the IP Clinic guided flow:
/// - Runs Step 1 (Understanding your idea) automatically
/// - Pauses with a dedicated **Submit & Continue** card for progressive follow-ups
/// - Automatically runs Steps 2–8 with live status indicators
/// - Fetches real OpenAlex papers & verifies DOIs via Crossref (keywords/DOIs only)
class PipelineScreen extends StatefulWidget {
  const PipelineScreen({
    super.key,
    required this.controller,
    required this.onOpenReport,
  });

  final AppController controller;
  final VoidCallback onOpenReport;

  @override
  State<PipelineScreen> createState() => _PipelineScreenState();
}

class _PipelineScreenState extends State<PipelineScreen> {
  final Map<String, TextEditingController> _qCtrls = {};
  final TextEditingController _keywordsCtrl = TextEditingController();

  @override
  void dispose() {
    for (final c in _qCtrls.values) {
      c.dispose();
    }
    _keywordsCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmAndSearchSources() async {
    final ctrl = widget.controller;
    if (_keywordsCtrl.text.trim().isEmpty) {
      _keywordsCtrl.text = ctrl.extractSearchQuery();
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Search research sources'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This exact keyword string will be sent to OpenAlex and Crossref. Your idea description, follow-up answers, and report stay on this device.',
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _keywordsCtrl,
              decoration: const InputDecoration(
                labelText: 'Search keywords',
                border: OutlineInputBorder(),
              ),
            ),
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
            label: const Text('Search'),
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

  Future<void> _confirmAndVerifyDois(AppController ctrl) async {
    final dois = ctrl.retrievedPapers
        .map((paper) => paper.doi.trim())
        .where((doi) => doi.isNotEmpty)
        .toSet()
        .toList();
    if (dois.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('These records do not contain any DOIs to check.'),
        ),
      );
      return;
    }
    final doiEditor = TextEditingController(text: dois.join('\n'));
    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Review DOI strings for Crossref'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Remove any DOI strings you do not want checked. No idea details will be sent.',
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: doiEditor,
                    minLines: 2,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'DOIs sent to Crossref',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Check these DOIs'),
            ),
          ],
        ),
      );
      if (ok == true) {
        final selectedDois = doiEditor.text
            .split(RegExp(r'[\s,;]+'))
            .map((doi) => doi.trim())
            .where((doi) => doi.isNotEmpty)
            .toSet();
        final existing = dois.map((doi) => doi.toLowerCase()).toSet();
        if (selectedDois.any((doi) => !existing.contains(doi.toLowerCase()))) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Only DOI strings attached to these records can be checked.',
                ),
              ),
            );
          }
          return;
        }
        if (ctrl.egressGate.mode == PrivacyMode.localOnly) {
          await ctrl.setPrivacyMode(PrivacyMode.search);
        }
        await ctrl.verifyRetrievedDoisWithCrossref(
          userConfirmed: true,
          selectedDois: selectedDois.toList(),
        );
      }
    } finally {
      doiEditor.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final cs = Theme.of(context).colorScheme;
    final doneCount = ctrl.stageResults.values
        .where((r) => r.status == StageStatus.done)
        .length;
    final allDone = doneCount == kPipelineStages.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Top status card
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
                            ? 'Your idea analysis'
                            : ctrl.idea.workingTitle,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Chip(
                      label: Text(
                        '$doneCount of ${kPipelineStages.length} steps',
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: doneCount / kPipelineStages.length,
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ctrl.pipelineStatusNote.isNotEmpty
                      ? ctrl.pipelineStatusNote
                      : '${ctrl.isRealModelLoaded ? "On-device AI" : "Preview mode"} • ${ctrl.selectedModelSpec.name}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: ctrl.isRunningPipeline
                          ? null
                          : ctrl.startAutomatedPipeline,
                      icon: Icon(
                        ctrl.isRunningPipeline
                            ? Icons.hourglass_top
                            : Icons.play_arrow,
                      ),
                      label: Text(
                        ctrl.isRunningPipeline
                            ? 'Running...'
                            : (doneCount > 0
                                  ? 'Restart pipeline'
                                  : 'Start analysis'),
                      ),
                    ),
                    if (allDone || doneCount > 0)
                      OutlinedButton.icon(
                        onPressed: widget.onOpenReport,
                        icon: const Icon(Icons.description_outlined),
                        label: Text(allDone ? 'Open report' : 'View progress'),
                      ),
                    OutlinedButton.icon(
                      onPressed: ctrl.isSearchingPapers
                          ? null
                          : _confirmAndSearchSources,
                      icon: const Icon(Icons.travel_explore),
                      label: const Text('Search sources'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Progressive follow-up pause card with explicit Submit & Continue button!
        if (ctrl.pipelinePausedForQuestions) ...[
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: cs.primaryContainer.withValues(alpha: 0.45),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: cs.primary, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.question_answer, color: cs.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'A few details to strengthen the analysis',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'These questions come from your idea summary. Answer what you can; you can skip anything and keep editing later.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  for (final q in ctrl.pendingQuestions) ...[
                    Builder(
                      builder: (_) {
                        final tc = _qCtrls.putIfAbsent(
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
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => ctrl.skipFollowUpsAndResume(
                          onAllDone: widget.onOpenReport,
                        ),
                        child: const Text('Skip'),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: () {
                          final answers = <String, String>{};
                          for (final q in ctrl.pendingQuestions) {
                            answers[q.id] = _qCtrls[q.id]?.text ?? '';
                          }
                          ctrl.submitFollowUpsAndResume(
                            answers: answers,
                            onAllDone: widget.onOpenReport,
                          );
                        },
                        icon: const Icon(Icons.send),
                        label: const Text('Continue analysis'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],

        // Real retrieved papers card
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
                          'Research Records Retrieved (${ctrl.retrievedPapers.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton(
                        onPressed: ctrl.isSearchingPapers
                            ? null
                            : () => _confirmAndVerifyDois(ctrl),
                        child: const Text('Verify DOIs'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (var i = 0; i < ctrl.retrievedPapers.length; i++) ...[
                    Builder(
                      builder: (_) {
                        final p = ctrl.retrievedPapers[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '[${i + 1}] ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: cs.primary,
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      'Source: ${p.sourceName}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                    Text(
                                      '${p.authors.take(3).join(', ')}${p.year != null ? ' (${p.year})' : ''}${p.venue.isNotEmpty ? ' • ${p.venue}' : ''}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            (p.verifiedByCrossref
                                                    ? Colors.green
                                                    : Colors.blueGrey)
                                                .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        p.verifiedByCrossref
                                            ? 'Verified in Crossref'
                                            : (p.doi.isNotEmpty
                                                  ? 'DOI ready to check'
                                                  : 'No DOI'),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: p.verifiedByCrossref
                                              ? Colors.green.shade800
                                              : Colors.blueGrey,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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

        // Clean 8-step vertical pipeline timeline
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final def in kPipelineStages)
                  _PipelineStepRow(
                    def: def,
                    result: ctrl.stageResults[def.id],
                    isActive:
                        ctrl.isRunningPipeline &&
                        ctrl.activeStageIndex == def.number - 1,
                    onRerun: ctrl.isRunningPipeline
                        ? null
                        : () => ctrl.runStage(def),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PipelineStepRow extends StatelessWidget {
  const _PipelineStepRow({
    required this.def,
    required this.result,
    required this.isActive,
    required this.onRerun,
  });

  final StageDefinition def;
  final StageResult? result;
  final bool isActive;
  final VoidCallback? onRerun;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final st = result?.status ?? StageStatus.idle;
    final color = switch (st) {
      StageStatus.done => Colors.green,
      StageStatus.running => cs.primary,
      StageStatus.failed => Colors.red,
      StageStatus.idle => cs.outline,
    };

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      leading: isActive || st == StageStatus.running
          ? const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.6),
            )
          : CircleAvatar(
              radius: 14,
              backgroundColor: color.withValues(alpha: 0.14),
              foregroundColor: color,
              child: st == StageStatus.done
                  ? const Icon(Icons.check, size: 16)
                  : st == StageStatus.failed
                  ? const Icon(Icons.close, size: 16)
                  : Text(
                      '${def.number}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
      title: Text(
        def.title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            st == StageStatus.failed
                ? (result?.error ?? 'Did not complete')
                : def.shortDesc,
            style: TextStyle(
              fontSize: 12,
              color: st == StageStatus.failed ? Colors.red : null,
            ),
          ),
          if (result?.status != StageStatus.running &&
              (result?.elapsedMs ?? 0) > 0)
            Text(
              '${_formatStageDuration(result?.elapsedMs ?? 0)}${result?.retried == true ? ' • retried once' : ''}',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: cs.onSurfaceVariant),
            ),
        ],
      ),
      trailing: st == StageStatus.done || st == StageStatus.failed
          ? IconButton(
              icon: const Icon(Icons.refresh, size: 18),
              tooltip: 'Re-run step',
              onPressed: onRerun,
            )
          : null,
    );
  }

  String _formatStageDuration(int milliseconds) {
    if (milliseconds < 1000) return '$milliseconds ms';
    final seconds = milliseconds / 1000;
    return seconds < 60
        ? '${seconds.toStringAsFixed(1)} sec'
        : '${(seconds / 60).toStringAsFixed(1)} min';
  }
}
