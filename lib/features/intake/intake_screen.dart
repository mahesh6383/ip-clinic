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
    required this.onOpenProtectionTriage,
  });

  final AppController controller;
  final VoidCallback onStartAnalysis;
  final VoidCallback onOpenProtectionTriage;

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
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: const [Color(0xFF26214D), Color(0xFF5749A8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: Color(0xFFBFB5FF),
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ctrl.isRealModelLoaded
                          ? 'Your private idea workspace'
                          : 'A guided path from idea to IP review',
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
                'Shape your idea, explore evidence, check risks, and prepare a clear brief for an IP expert.',
                style: TextStyle(
                  color: Color(0xFFE9E7F5),
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              const Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _JourneyPill(label: 'Describe', active: true),
                  _JourneyPill(label: 'Analyse'),
                  _JourneyPill(label: 'Prepare'),
                  _JourneyPill(label: 'Review'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
            side: BorderSide(color: cs.primary.withValues(alpha: 0.2)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(17),
            onTap: widget.onOpenProtectionTriage,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.route_outlined, color: cs.primary),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quick protection check',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Answer 8 quick questions to explore IP routes.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, size: 16, color: cs.primary),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Quick actions row
        Row(
          children: [
            Expanded(
              child: Text(
                'Start with your idea',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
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
                    const Text(
                      'Already public?',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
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
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () async {
            await _saveCurrent();
            widget.onStartAnalysis();
          },
          icon: const Icon(Icons.arrow_forward),
          label: const Text(
            'Continue to analysis',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'You can add more detail later. Your answers stay on this device in Local only mode.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _JourneyPill extends StatelessWidget {
  const _JourneyPill({required this.label, this.active = false});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: active ? Colors.white : Colors.white.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: Colors.white.withValues(alpha: .24)),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: active ? const Color(0xFF342B71) : Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
