import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../intake/idea_models.dart';

/// Clean, low-friction idea starter screen.
///
/// Only asks the 4 core questions upfront; targeted follow-ups are surfaced
/// progressively *inside* the pipeline based on the idea's topic and gaps.
class IntakeScreen extends StatefulWidget {
  const IntakeScreen({
    super.key,
    required this.controller,
    required this.onStartAnalysis,
  });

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

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _problem = TextEditingController();
    _solution = TextEditingController();
    _disclosureDates = TextEditingController();
    _syncFromIdea(widget.controller.idea);
  }

  void _syncFromIdea(IdeaInput idea) {
    _title.text = idea.workingTitle;
    _problem.text = idea.problem;
    _solution.text = idea.solution;
    _disclosureDates.text = idea.disclosureDates;
  }

  Future<void> _saveCurrent() async {
    final idea = widget.controller.idea;
    idea
      ..workingTitle = _title.text.trim()
      ..problem = _problem.text.trim()
      ..solution = _solution.text.trim()
      ..disclosureDates = _disclosureDates.text.trim();
    await widget.controller.saveIdea(idea);
  }

  @override
  void dispose() {
    _title.dispose();
    _problem.dispose();
    _solution.dispose();
    _disclosureDates.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final idea = ctrl.idea;
    final cs = Theme.of(context).colorScheme;
    final kinds = const [
      ('software_ai', 'Software / AI', Icons.psychology_outlined),
      ('device', 'Device', Icons.memory_outlined),
      ('bio_chem_materials', 'Bio / Chem', Icons.science_outlined),
      ('process', 'Process', Icons.alt_route),
      ('product_design', 'Design', Icons.design_services_outlined),
      ('other', 'Other', Icons.lightbulb_outline),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Hero workspace banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [cs.primary, cs.tertiary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_user_outlined, color: Colors.white, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ctrl.isRealModelLoaded
                          ? 'Sandboxed on-device AI ready'
                          : 'Private IP Disclosure Studio',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Start with just the basics. Follow-up questions appear dynamically as the pipeline analyzes your idea — keeping everything inside your device sandbox.',
                style: TextStyle(color: Colors.white, fontSize: 13.5, height: 1.35),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Quick actions row
        Row(
          children: [
            Expanded(
              child: Text(
                '1. Core Idea',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                await ctrl.loadNextSampleIdea();
                setState(() => _syncFromIdea(ctrl.idea));
              },
              icon: const Icon(Icons.auto_fix_high, size: 18),
              label: const Text('Try sample'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Category chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kinds.map((k) {
            final selected = idea.kind == k.$1;
            return ChoiceChip(
              avatar: Icon(k.$3, size: 18),
              label: Text(k.$2),
              selected: selected,
              onSelected: (_) async {
                idea.kind = k.$1;
                await _saveCurrent();
                setState(() {});
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // Minimal core fields card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _title,
                  decoration: const InputDecoration(
                    labelText: 'Working title',
                    hintText: 'e.g. Solar-Powered Grain Moisture Indicator',
                    prefixIcon: Icon(Icons.title),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveCurrent(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _problem,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'What problem are you solving?',
                    hintText: 'Who experiences it and what goes wrong today?',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveCurrent(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _solution,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'How does your solution work?',
                    hintText: 'Plain summary of the key idea or mechanism.',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveCurrent(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text('Already public?', style: TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'no', label: Text('No')),
                        ButtonSegment(value: 'partly', label: Text('Partly')),
                        ButtonSegment(value: 'not_sure', label: Text('Unsure')),
                      ],
                      selected: {idea.alreadyPublic},
                      onSelectionChanged: (sel) async {
                        idea.alreadyPublic = sel.first;
                        await _saveCurrent();
                        setState(() {});
                      },
                    ),
                  ],
                ),
                if (idea.alreadyPublic != 'no') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _disclosureDates,
                    decoration: const InputDecoration(
                      labelText: 'Where / when was it shared?',
                      hintText: 'Poster, paper, GitHub commit, or demo date',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _saveCurrent(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: () async {
            await _saveCurrent();
            widget.onStartAnalysis();
          },
          icon: const Icon(Icons.arrow_forward),
          label: const Text(
            'Continue to Guided Pipeline',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'No extra forms now — deeper questions adapt as you run each stage.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
