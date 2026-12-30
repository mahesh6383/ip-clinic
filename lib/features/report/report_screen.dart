import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/app_controller.dart';
import '../../core/guardrails/guardrails.dart';
import '../intake/idea_models.dart';
import '../checklist/filing_checklist.dart';
import '../quick_check/quick_check.dart';
import '../triage/protection_triage.dart';
import 'manuscript_formatter.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({
    super.key,
    required this.controller,
    required this.onOpenIdea,
    required this.onOpenComparison,
  });
  final AppController controller;
  final VoidCallback onOpenIdea;
  final VoidCallback onOpenComparison;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  bool _savingPdf = false;

  Future<void> _exportPdf() async {
    setState(() => _savingPdf = true);
    try {
      final path = await widget.controller.exportPdf();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF saved to:\n$path'),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
    } finally {
      if (mounted) setState(() => _savingPdf = false);
    }
  }

  void _copy(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $label'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final R = ctrl.stageResults;
    final cs = Theme.of(context).colorScheme;
    final manuscript = ManuscriptFormatter.buildDraft(
      idea: ctrl.idea,
      stageResults: R,
      retrievedPapers: ctrl.retrievedPapers,
    );

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REPORT WORKSPACE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w800,
                          color: cs.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ctrl.idea.workingTitle.isEmpty
                            ? 'Your IP brief'
                            : ctrl.idea.workingTitle,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: _savingPdf ? null : _exportPdf,
                  icon: _savingPdf
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: Text(_savingPdf ? 'Saving...' : 'Save PDF'),
                ),
              ],
            ),
          ),
          const TabBar(
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.label,
            tabs: [
              Tab(
                icon: Icon(Icons.dashboard_outlined, size: 18),
                text: 'Brief',
              ),
              Tab(
                icon: Icon(Icons.assignment_outlined, size: 18),
                text: 'Intake',
              ),
              Tab(
                icon: Icon(Icons.edit_note_outlined, size: 18),
                text: 'Draft',
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // Steps 1–7 follow the earlier stage-by-stage Brief flow.
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Research support, not legal advice. Nothing here says your idea is new, patentable or free to use. Verify every source with an IP expert.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    if (ctrl.quickCheckResult != null && R.isEmpty)
                      _buildQuickCheckReport(context, ctrl.quickCheckResult!)
                    else ...[
                      _stageStep(context, 1, 'Understand the idea', _buildOverviewCard(context, ctrl, R['clarify'], R['polish'])),
                      _stageStep(context, 2, 'Read the research', _buildLiteratureCard(context, ctrl, R['literature'])),
                      _stageStep(context, 3, 'Plan prior-art search', _buildPriorArtCard(context, ctrl, R['priorart'])),
                      _stageStep(context, 4, 'Explore the market', _buildMarketCard(context, R['market'])),
                      _stageStep(context, 5, 'Consider significance', _buildSignificanceCard(context, R['significance'])),
                      _stageStep(context, 6, 'Check risks', _buildRisksCard(context, ctrl.idea, R['risks'])),
                      _stageStep(context, 7, 'Review the evidence', _buildReviewCard(context, R['review']), isLast: true),
                    ],
                  ],
                ),

                // Step 8 and file completeness are grouped in the Intake tab.
                _buildPolishedIntakeTab(context, ctrl, R['polish'], cs),

                // Tab 3: Live First-Draft IP Manuscript
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _copy(context, manuscript, 'manuscript draft'),
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Copy draft'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: cs.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: SelectableText(
                          manuscript,
                          style: const TextStyle(fontSize: 13.5, height: 1.48),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stageStep(BuildContext context, int number, String title, Widget content, {bool isLast = false}) {
    final cs = Theme.of(context).colorScheme;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(width: 36, child: Column(children: [
          Container(width: 30, height: 30, alignment: Alignment.center, decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle), child: Text('$number', style: TextStyle(color: cs.onPrimary, fontWeight: FontWeight.w800))),
          if (!isLast) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 4), color: cs.outlineVariant)),
        ])),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))), content])),
      ]),
    );
  }

  Widget _buildQuickCheckReport(BuildContext context, QuickCheckResult result) {
    final ctrl = widget.controller;
    return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('On-device quick check', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(ctrl.idea.workingTitle.isEmpty ? 'Untitled idea' : ctrl.idea.workingTitle, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      const Text('This screening organizes information for an IP expert. It is not legal advice or a novelty or patentability opinion.'),
      const Divider(height: 24),
      Text('File completeness · ${result.checklist.completeCount}/${result.checklist.items.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
      ...result.checklist.items.map((item) => ListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(item.title), subtitle: Text(item.detail), trailing: Text(item.status.label))),
      const Divider(height: 24),
      const Text('Protection routes', style: TextStyle(fontWeight: FontWeight.w700)),
      if (ctrl.protectionTriage == null)
        const Text('Protection questions have not been answered yet.')
      else ...ctrl.protectionTriageConfig!.routes.map((route) {
        final routeResult = ctrl.protectionTriage!.results.where((entry) => entry.routeId == route.id).firstOrNull;
        final status = routeResult?.status.label ?? 'Unclear';
        return ListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(route.name), subtitle: Text('$status · ${route.nextStep}'));
      }),
      const Divider(height: 24),
      const Text('Section 3 keyword screening', style: TextStyle(fontWeight: FontWeight.w700)),
      const Text('Unclear items need assessment. A missing keyword is not a conclusion.'),
      ...result.section3.map((row) => ListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text('${row.clause.id} · ${row.clause.label}'), subtitle: Text(row.reason), trailing: Text(row.flag == Section3Flag.possible ? 'Possible signal' : 'Unclear'))),
      Text(result.reviewed ? 'Reviewed content' : 'Legal content not yet expert reviewed · Source: ${result.source}', style: Theme.of(context).textTheme.bodySmall),
    ])));
  }

  Widget _sectionCard(
    BuildContext context,
    String title,
    String sub,
    Widget body,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(sub, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            body,
          ],
        ),
      ),
    );
  }

  Widget _pending(String label) => Text(
    '$label — run the pipeline to fill this section live.',
    style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13),
  );

  Widget _sub(String text) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 4),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
    ),
  );

  List<dynamic> _safeList(dynamic v) => v is List ? v : const [];

  List<Map> _safeMapList(dynamic v) =>
      v is List ? v.whereType<Map>().toList() : const [];

  List<String> _safeStringList(dynamic v) {
    if (v is List) {
      return v
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    if (v is String && v.trim().isNotEmpty) return [v.trim()];
    return const [];
  }

  Widget _buildChecklistCard(BuildContext context, AppController ctrl) {
    final checklist = FilingChecklist.evaluate(
      idea: ctrl.idea,
      retrievedPapers: ctrl.retrievedPapers,
    );
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Filing file checklist',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Tracks information in your file. It is not a chance of grant.',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${checklist.completeCount}/${checklist.items.length}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenIdea,
                  child: const Text('Idea'),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: checklist.completion,
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in checklist.items)
              _ChecklistRow(
                item: item,
                onEdit: () => _editChecklistItem(context, ctrl, item),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _editChecklistItem(
    BuildContext context,
    AppController ctrl,
    FilingChecklistItem item,
  ) async {
    final idea = ctrl.idea;
    final field = switch (item.id) {
      'distinguishing_features' => idea.distinguishingFeatures,
      'inventors_collaborators' => idea.coInventorsAndCollaborators,
      'ownership' => idea.ownershipNotes,
      'evidence' => idea.evidenceAndTests,
      'searches' => idea.searchesDone,
      'licences' => idea.softwareAndDatasetLicences,
      _ => '',
    };
    final controller = TextEditingController(text: field);
    final problemController = TextEditingController(text: idea.problem);
    final solutionController = TextEditingController(text: idea.solution);
    final disclosureDatesController = TextEditingController(
      text: idea.disclosureDates,
    );
    var disclosureStatus = idea.alreadyPublic;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Update ${item.title.toLowerCase()}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (item.id == 'problem_solution') ...[
                    TextField(
                      controller: problemController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Problem'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: solutionController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Solution'),
                    ),
                  ] else if (item.id == 'disclosures') ...[
                    DropdownButtonFormField<String>(
                      initialValue: disclosureStatus,
                      decoration: const InputDecoration(
                        labelText: 'Already public',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'no', child: Text('No')),
                        DropdownMenuItem(
                          value: 'partly',
                          child: Text('Partly'),
                        ),
                        DropdownMenuItem(value: 'yes', child: Text('Yes')),
                        DropdownMenuItem(
                          value: 'not_sure',
                          child: Text('Not sure'),
                        ),
                      ],
                      onChanged: (value) => setDialogState(
                        () => disclosureStatus = value ?? 'not_sure',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: disclosureDatesController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'What was shared and when?',
                      ),
                    ),
                  ] else
                    TextField(
                      controller: controller,
                      autofocus: true,
                      minLines: 3,
                      maxLines: 7,
                      decoration: InputDecoration(
                        labelText: item.title,
                        hintText: _checklistHint(item.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save details'),
            ),
          ],
        ),
      ),
    );
    final updatedField = controller.text.trim();
    final updatedProblem = problemController.text.trim();
    final updatedSolution = solutionController.text.trim();
    final updatedDisclosureDates = disclosureDatesController.text.trim();
    controller.dispose();
    problemController.dispose();
    solutionController.dispose();
    disclosureDatesController.dispose();
    if (saved != true) return;
    if (item.id == 'problem_solution') {
      idea.problem = updatedProblem;
      idea.solution = updatedSolution;
    } else if (item.id == 'distinguishing_features') {
      idea.distinguishingFeatures = updatedField;
    } else if (item.id == 'inventors_collaborators') {
      idea.coInventorsAndCollaborators = updatedField;
    } else if (item.id == 'ownership') {
      idea.ownershipNotes = updatedField;
    } else if (item.id == 'evidence') {
      idea.evidenceAndTests = updatedField;
    } else if (item.id == 'searches') {
      idea.searchesDone = updatedField;
    } else if (item.id == 'licences') {
      idea.softwareAndDatasetLicences = updatedField;
    } else if (item.id == 'disclosures') {
      idea.alreadyPublic = disclosureStatus;
      idea.disclosureDates = updatedDisclosureDates;
    }
    await ctrl.saveIdea(idea);
    if (mounted) setState(() {});
  }

  String _checklistHint(String id) => switch (id) {
    'distinguishing_features' => 'What differs from approaches you know?',
    'inventors_collaborators' => 'List names/roles or confirm none.',
    'ownership' => 'Agreements, college/employer terms, resources, funding.',
    'evidence' => 'Tests, measurements, evidence, or state none so far.',
    'searches' => 'Where you searched and the terms or dates used.',
    'licences' => 'Software, datasets, licence names, or not applicable.',
    _ => '',
  };

  Widget _buildOverviewCard(
    BuildContext context,
    AppController ctrl,
    StageResult? res,
    StageResult? polishRes,
  ) {
    if (res == null || res.status != StageStatus.done) {
      return _sectionCard(
        context,
        '1. Overview',
        'Your idea, restated clearly',
        _overviewFromIntake(ctrl.idea),
      );
    }
    final d = res.data;
    final polish = polishRes?.data ?? const <String, dynamic>{};
    final problem = _firstNonEmpty(
      d['problem'],
      ctrl.idea.problem,
      polish['problem_statement'],
    );
    final solution = _firstNonEmpty(
      d['solution'],
      ctrl.idea.solution,
      polish['solution_summary'],
    );
    final effect = _firstNonEmpty(
      d['technical_effect'],
      polish['technical_effect'],
    );
    final restatement = _firstNonEmpty(
      d['restatement'],
      _composeOverview(ctrl.idea, problem, solution),
    );
    return _sectionCard(
      context,
      '1. Overview',
      'Your idea, restated clearly',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            restatement,
            style: const TextStyle(fontSize: 13.5, height: 1.4),
          ),
          _sub('Problem'),
          Text(problem, style: const TextStyle(fontSize: 13)),
          _sub('Solution'),
          Text(solution, style: const TextStyle(fontSize: 13)),
          _sub('Technical effect'),
          Text(effect, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _overviewFromIntake(IdeaInput idea) {
    final problem = _firstNonEmpty(idea.problem);
    final solution = _firstNonEmpty(idea.solution);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _composeOverview(idea, problem, solution),
          style: const TextStyle(fontSize: 13.5, height: 1.4),
        ),
        _sub('Problem'),
        Text(problem, style: const TextStyle(fontSize: 13)),
        _sub('Solution'),
        Text(solution, style: const TextStyle(fontSize: 13)),
        _sub('Technical effect'),
        const Text(
          'Not provided yet. Add a measurable effect or baseline comparison.',
          style: TextStyle(fontSize: 13),
        ),
      ],
    );
  }

  String _firstNonEmpty(dynamic first, [dynamic second, dynamic third]) {
    for (final value in [first, second, third]) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    return 'Not provided yet.';
  }

  String _composeOverview(IdeaInput idea, String problem, String solution) {
    if (problem == 'Not provided yet.' && solution == 'Not provided yet.') {
      return idea.workingTitle.trim().isEmpty
          ? 'Add a problem and proposed solution to begin the idea overview.'
          : 'The current idea is titled “${idea.workingTitle.trim()}”. Add a problem and proposed solution to complete this overview.';
    }
    if (problem == 'Not provided yet.') {
      return 'The proposed solution is: $solution';
    }
    if (solution == 'Not provided yet.') {
      return 'The idea addresses this problem: $problem';
    }
    return 'The idea addresses $problem through this proposed solution: $solution';
  }

  Widget _buildLiteratureCard(
    BuildContext context,
    AppController ctrl,
    StageResult? res,
  ) {
    if (res == null || res.status != StageStatus.done) {
      return _sectionCard(
        context,
        '2. Literature review',
        'Real papers from OpenAlex',
        _pending('Waiting for Step 2'),
      );
    }
    final d = res.data;
    final themes = _safeMapList(d['themes']);
    return _sectionCard(
      context,
      '2. Literature review',
      'Linked to real retrieved papers',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final t in themes) ...[
            Text(
              '• ${t['name']}: ${t['summary']}',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 4),
          ],
          if (ctrl.retrievedPapers.isNotEmpty) ...[
            _sub('Retrieved scholarly records'),
            for (var i = 0; i < ctrl.retrievedPapers.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '[${i + 1}] ${ctrl.retrievedPapers[i].toCitationLine()}${ctrl.retrievedPapers[i].verifiedByCrossref ? ' [Crossref ✓]' : ''}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ] else
            const Text(
              'No online papers attached yet. Use "Fetch real papers" on the Pipeline tab to retrieve OpenAlex sources.',
              style: TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic),
            ),
        ],
      ),
    );
  }

  Widget _buildPriorArtCard(
    BuildContext context,
    AppController ctrl,
    StageResult? res,
  ) {
    final links = Guardrails.buildPatentSearchLinks(
      ctrl.extractKeywordsForPatentLinks(),
    );
    if (res == null || res.status != StageStatus.done) {
      return _sectionCard(
        context,
        '3. Prior-art search plan',
        'Search strings & patent databases',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _pending('Waiting for Step 3'),
            const SizedBox(height: 6),
            _comparisonAction(),
          ],
        ),
      );
    }
    final d = res.data;
    final strings = _safeMapList(d['search_strings']);
    return _sectionCard(
      context,
      '3. Prior-art search plan',
      'A plan for your own search',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in strings) ...[
            _sub((s['label'] ?? 'Search string').toString()),
            Row(
              children: [
                Expanded(
                  child: Text(
                    (s['query'] ?? '').toString(),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 17),
                  onPressed: () => _copy(
                    context,
                    (s['query'] ?? '').toString(),
                    'search string',
                  ),
                ),
              ],
            ),
          ],
          _sub('Search databases'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: links.entries
                .map(
                  (e) => ActionChip(
                    avatar: const Icon(Icons.copy, size: 14),
                    label: Text(e.key, style: const TextStyle(fontSize: 12)),
                    onPressed: () => _copy(context, e.value, '${e.key} link'),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 7),
          _comparisonAction(),
        ],
      ),
    );
  }

  Widget _comparisonAction() => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: widget.onOpenComparison,
      icon: const Icon(Icons.compare_arrows, size: 18),
      label: const Text('Compare idea features with source text'),
    ),
  );

  Widget _buildMarketCard(BuildContext context, StageResult? res) {
    if (res == null || res.status != StageStatus.done) {
      return _sectionCard(
        context,
        '4. Market & demand',
        'Qualitative framework (no figures)',
        _pending('Waiting for Step 4'),
      );
    }
    final d = res.data;
    final segs = _safeMapList(d['segments']);
    final alternatives = _safeMapList(d['alternatives']);
    final demandSignals = _safeMapList(d['demand_signals_to_check']);
    final next = _safeStringList(d['validate_next']);
    final barriers = _safeStringList(d['adoption_barriers']);
    final businessModels = _safeStringList(d['business_model_options']);
    return _sectionCard(
      context,
      '4. Market & demand',
      'No market figures shown on purpose',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (segs.isEmpty &&
              alternatives.isEmpty &&
              demandSignals.isEmpty &&
              barriers.isEmpty &&
              businessModels.isEmpty &&
              next.isEmpty)
            const Text(
              'This stage did not return market details. Use the prompts below to validate the opportunity with real users.',
              style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
            ),
          if (segs.isNotEmpty) _sub('Potential user groups'),
          for (final s in segs)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• ${_firstNonEmpty(s['name'], 'User group')}: ${_firstNonEmpty(s['need'], s['why_they_care'])}',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          if (alternatives.isNotEmpty) ...[
            _sub('Alternatives to compare'),
            for (final a in alternatives)
              Text(
                '• ${_firstNonEmpty(a['type'], 'Alternative')}: ${_firstNonEmpty(a['examples_to_look_up'], a['gap'])}',
                style: const TextStyle(fontSize: 12.5),
              ),
          ],
          if (demandSignals.isNotEmpty) ...[
            _sub('Demand signals to check'),
            for (final s in demandSignals)
              Text(
                '• ${_firstNonEmpty(s['signal'])}${(s['where_to_check'] ?? '').toString().trim().isEmpty ? '' : ' — check ${s['where_to_check']}'}',
                style: const TextStyle(fontSize: 12.5),
              ),
          ],
          if (barriers.isNotEmpty) ...[
            _sub('Adoption barriers'),
            for (final item in barriers)
              Text('• $item', style: const TextStyle(fontSize: 12.5)),
          ],
          if (businessModels.isNotEmpty) ...[
            _sub('Business model options to explore'),
            for (final item in businessModels)
              Text('• $item', style: const TextStyle(fontSize: 12.5)),
          ],
          if (next.isNotEmpty) ...[
            _sub('Ask real people next'),
            for (final q in next)
              Text('• $q', style: const TextStyle(fontSize: 12.5)),
          ],
        ],
      ),
    );
  }

  Widget _buildSignificanceCard(BuildContext context, StageResult? res) {
    if (res == null || res.status != StageStatus.done) {
      return _sectionCard(
        context,
        '5. Significance & impact',
        'Why it may matter & SDGs',
        _pending('Waiting for Step 5'),
      );
    }
    final d = res.data;
    final sdgs = _safeMapList(d['sdg']);
    return _sectionCard(
      context,
      '5. Significance & impact',
      'Why it may matter and how to show it',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (d['why_it_matters'] ?? '').toString(),
            style: const TextStyle(fontSize: 13),
          ),
          if (sdgs.isNotEmpty) ...[
            _sub('UN Sustainable Development Goals'),
            for (final s in sdgs)
              Text(
                '• SDG ${s['number']}: ${s['goal']} — ${s['link']}',
                style: const TextStyle(fontSize: 12.5),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildRisksCard(
    BuildContext context,
    IdeaInput idea,
    StageResult? res,
  ) {
    if (res == null || res.status != StageStatus.done) {
      return _sectionCard(
        context,
        '6. Risks & Section 3',
        'Patents Act, 1970 checklist',
        _pending('Waiting for Step 6'),
      );
    }
    final d = res.data;
    final list = _safeList(d['section3'] ?? d['section_3_checklist']);
    return _sectionCard(
      context,
      '6. Risks & Section 3 checklist',
      'Signals to discuss with an IP expert — not legal conclusions',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final entry in list.whereType<Map>()) ...[
            Builder(
              builder: (_) {
                final flag = (entry['flag'] ?? entry['status'] ?? 'unclear')
                    .toString();
                final color = switch (flag) {
                  'unlikely' => Colors.green,
                  'possible' => Colors.orange,
                  _ => Colors.blueGrey,
                };
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 44,
                        child: Text(
                          (entry['id'] ?? entry['clause'] ?? '').toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 1,
                        ),
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          flag,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          (entry['why'] ?? entry['reason'] ?? '').toString(),
                          style: const TextStyle(fontSize: 12),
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
    );
  }

  Widget _buildReviewCard(BuildContext context, StageResult? res) {
    if (res == null || res.status != StageStatus.done) {
      return _sectionCard(
        context,
        '7. Critical review',
        'Checks references & confidence',
        _pending('Waiting for Step 7'),
      );
    }
    final d = res.data;
    final conf = (d['overall_confidence'] ?? d['confidence'] ?? 'low')
        .toString();
    final missing = _safeList(d['missing_info'] ?? d['missing_information']);
    return _sectionCard(
      context,
      '7. Critical review',
      'Confidence check & missing details',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Confidence: ',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              Chip(label: Text(conf), visualDensity: VisualDensity.compact),
            ],
          ),
          if ((d['confidence_reason'] ?? '').toString().isNotEmpty)
            Text(
              d['confidence_reason'].toString(),
              style: const TextStyle(fontSize: 13),
            ),
          if (missing.isNotEmpty) ...[
            _sub('Missing before filing'),
            for (final m in missing)
              Text('• $m', style: const TextStyle(fontSize: 12.5)),
          ],
        ],
      ),
    );
  }

  Widget _buildPolishedIntakeTab(
    BuildContext context,
    AppController ctrl,
    StageResult? polishRes,
    ColorScheme cs,
  ) {
    final p = polishRes?.data ?? const <String, dynamic>{};
    final fields = <(String, String)>[
      ('Title', (p['title'] ?? ctrl.idea.workingTitle).toString()),
      (
        'Problem statement',
        (p['problem_statement'] ?? ctrl.idea.problem).toString(),
      ),
      (
        'Solution summary',
        (p['solution_summary'] ?? ctrl.idea.solution).toString(),
      ),
      ('Technical effect', (p['technical_effect'] ?? '').toString()),
      ('What may be new (verify)', (p['what_may_be_new'] ?? '').toString()),
      ('Distinguishing features', ctrl.idea.distinguishingFeatures),
      ('Public disclosure dates', ctrl.idea.disclosureDates),
      ('Inventors and collaborators', ctrl.idea.coInventorsAndCollaborators),
      ('Ownership and funding context', ctrl.idea.ownershipNotes),
      ('Evidence and test results', ctrl.idea.evidenceAndTests),
      ('Searches completed', ctrl.idea.searchesDone),
      ('Software and data licences', ctrl.idea.softwareAndDatasetLicences),
      (
        'Keywords',
        (p['keywords'] is List) ? (p['keywords'] as List).join(', ') : '',
      ),
      (
        'Prior art known',
        (p['prior_art_known'] is List)
            ? (p['prior_art_known'] as List).join('\n')
            : '',
      ),
      (
        'Stage & disclosure',
        (p['stage_and_disclosure'] ??
                '${ctrl.idea.stage} • public: ${ctrl.idea.alreadyPublic}')
            .toString(),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _buildChecklistCard(context, ctrl),
        for (final f in fields)
          if (f.$2.trim().isNotEmpty)
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: cs.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            f.$1,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, size: 17),
                          onPressed: () => _copy(context, f.$2, f.$1),
                        ),
                      ],
                    ),
                    SelectableText(
                      f.$2,
                      style: const TextStyle(fontSize: 13.5, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.item, required this.onEdit});

  final FilingChecklistItem item;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (color, icon) = switch (item.status) {
      FileItemStatus.complete => (const Color(0xFF2B796D), Icons.check_circle),
      FileItemStatus.missing => (
        const Color(0xFF9B4651),
        Icons.radio_button_unchecked,
      ),
      FileItemStatus.needsAttention => (
        const Color(0xFF9A6A24),
        Icons.error_outline,
      ),
    };
    return Container(
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      item.status.label,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.detail,
                  style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Edit ${item.title.toLowerCase()}',
            onPressed: onEdit,
            icon: Icon(Icons.edit_outlined, size: 17, color: cs.primary),
          ),
        ],
      ),
    );
  }
}
