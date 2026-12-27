import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import 'idea_models.dart';

class IntakeScreen extends StatefulWidget {
  const IntakeScreen({super.key, required this.controller, required this.onStartAnalysis});
  final AppController controller;
  final VoidCallback onStartAnalysis;

  @override
  State<IntakeScreen> createState() => _IntakeScreenState();
}

class _IntakeScreenState extends State<IntakeScreen> {
  late final TextEditingController _title;
  late final TextEditingController _problem;
  late final TextEditingController _solution;
  late final TextEditingController _disclosureDates;
  late final TextEditingController _closeWork;
  late final TextEditingController _applicant;
  late final TextEditingController _coInventors;
  late final TextEditingController _funding;
  late final TextEditingController _sponsors;
  late final TextEditingController _licences;
  late final TextEditingController _helpNeeded;
  final Map<String, TextEditingController> _followUpCtrls = {};

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _problem = TextEditingController();
    _solution = TextEditingController();
    _disclosureDates = TextEditingController();
    _closeWork = TextEditingController();
    _applicant = TextEditingController();
    _coInventors = TextEditingController();
    _funding = TextEditingController();
    _sponsors = TextEditingController();
    _licences = TextEditingController();
    _helpNeeded = TextEditingController();
    _syncFromIdea(widget.controller.idea);
  }

  void _syncFromIdea(IdeaInput idea) {
    _title.text = idea.workingTitle;
    _problem.text = idea.problem;
    _solution.text = idea.solution;
    _disclosureDates.text = idea.disclosureDates;
    _closeWork.text = idea.knownCloseWork;
    _applicant.text = idea.applicantAndSupervisor;
    _coInventors.text = idea.coInventorsAndCollaborators;
    _funding.text = idea.courseworkOrFunding;
    _sponsors.text = idea.resourcesAndSponsors;
    _licences.text = idea.softwareAndDatasetLicences;
    _helpNeeded.text = idea.helpNeeded;
    for (final entry in idea.followUpAnswers.entries) {
      _followUpCtrls.putIfAbsent(entry.key, TextEditingController.new).text = entry.value;
    }
  }

  Future<void> _saveCurrent() async {
    final idea = widget.controller.idea;
    idea
      ..workingTitle = _title.text.trim()
      ..problem = _problem.text.trim()
      ..solution = _solution.text.trim()
      ..disclosureDates = _disclosureDates.text.trim()
      ..knownCloseWork = _closeWork.text.trim()
      ..applicantAndSupervisor = _applicant.text.trim()
      ..coInventorsAndCollaborators = _coInventors.text.trim()
      ..courseworkOrFunding = _funding.text.trim()
      ..resourcesAndSponsors = _sponsors.text.trim()
      ..softwareAndDatasetLicences = _licences.text.trim()
      ..helpNeeded = _helpNeeded.text.trim();
    for (final entry in _followUpCtrls.entries) {
      idea.followUpAnswers[entry.key] = entry.value.text.trim();
    }
    await widget.controller.saveIdea(idea);
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _problem,
      _solution,
      _disclosureDates,
      _closeWork,
      _applicant,
      _coInventors,
      _funding,
      _sponsors,
      _licences,
      _helpNeeded,
      ..._followUpCtrls.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final idea = ctrl.idea;
    final kindLabels = ctrl.kindLabels.isEmpty
        ? const {
            'device': 'Device / Hardware',
            'software_ai': 'Software / AI',
            'bio_chem_materials': 'Bio / Chemistry / Materials',
            'process': 'Process / Method',
            'product_design': 'Product / Design',
            'other': 'Other',
          }
        : ctrl.kindLabels;
    final questions = ctrl.questionsByKind[idea.kind] ?? const [];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Describe your idea', style: Theme.of(context).textTheme.titleLarge),
                    TextButton.icon(
                      onPressed: () async {
                        await ctrl.loadNextSampleIdea();
                        setState(() => _syncFromIdea(ctrl.idea));
                      },
                      icon: const Icon(Icons.auto_fix_high),
                      label: const Text('Load sample idea'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: kindLabels.containsKey(idea.kind) ? idea.kind : 'other',
                  decoration: const InputDecoration(
                    labelText: 'Kind of idea',
                    border: OutlineInputBorder(),
                  ),
                  items: kindLabels.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  onChanged: (v) async {
                    if (v == null) return;
                    idea.kind = v;
                    await _saveCurrent();
                    setState(() {});
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _title,
                  decoration: const InputDecoration(
                    labelText: 'Working title',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveCurrent(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _problem,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Problem and who has it',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveCurrent(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _solution,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Proposed solution',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveCurrent(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: idea.stage,
                        decoration: const InputDecoration(
                          labelText: 'Stage',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'idea', child: Text('Idea')),
                          DropdownMenuItem(value: 'designing', child: Text('Designing')),
                          DropdownMenuItem(value: 'prototype', child: Text('Prototype')),
                          DropdownMenuItem(value: 'tested', child: Text('Tested')),
                          DropdownMenuItem(value: 'in_use', child: Text('In use')),
                        ],
                        onChanged: (v) async {
                          if (v == null) return;
                          idea.stage = v;
                          await _saveCurrent();
                          setState(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: idea.alreadyPublic,
                        decoration: const InputDecoration(
                          labelText: 'Already public?',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'no', child: Text('No')),
                          DropdownMenuItem(value: 'partly', child: Text('Partly')),
                          DropdownMenuItem(value: 'not_sure', child: Text('Not sure')),
                        ],
                        onChanged: (v) async {
                          if (v == null) return;
                          idea.alreadyPublic = v;
                          await _saveCurrent();
                          setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
                if (idea.alreadyPublic != 'no') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _disclosureDates,
                    decoration: const InputDecoration(
                      labelText: 'Public disclosure details and dates',
                      hintText: 'e.g. Demo day poster on 2026-10-14',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _saveCurrent(),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _closeWork,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Close work you already know (papers, products, repos)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveCurrent(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (questions.isNotEmpty)
          Card(
            child: ExpansionTile(
              initiallyExpanded: true,
              title: Text('Follow-up questions (${questions.length})'),
              subtitle: const Text('Stored as editable JSON in assets/config/'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: questions.map((q) {
                final c = _followUpCtrls.putIfAbsent(
                  q.id,
                  () => TextEditingController(text: idea.followUpAnswers[q.id] ?? ''),
                );
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextField(
                    controller: c,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: q.prompt,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => _saveCurrent(),
                  ),
                );
              }).toList(),
            ),
          ),
        const SizedBox(height: 12),
        Card(
          child: ExpansionTile(
            title: const Text('Expert intake sheet details (optional now)'),
            subtitle: const Text('Inventors, funding, resources, licences'),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              _intakeField(_applicant, 'Applicant and supervisor'),
              _intakeField(_coInventors, 'Co-inventors and external collaborators'),
              _intakeField(_funding, 'Links to coursework, employment or funding'),
              _intakeField(_sponsors, 'Organisation resources and sponsors'),
              _intakeField(_licences, 'Software and datasets with licences'),
              _intakeField(_helpNeeded, 'Help needed'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            await _saveCurrent();
            widget.onStartAnalysis();
          },
          icon: const Icon(Icons.play_arrow),
          label: const Text('Save & go to 8-stage analysis'),
        ),
      ],
    );
  }

  Widget _intakeField(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TextField(
          controller: c,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          onChanged: (_) => _saveCurrent(),
        ),
      );
}
