import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import 'protection_triage.dart';

class ProtectionTriageScreen extends StatefulWidget {
  const ProtectionTriageScreen({
    super.key,
    required this.controller,
    required this.onOpenAcademy,
  });

  final AppController controller;
  final VoidCallback onOpenAcademy;

  @override
  State<ProtectionTriageScreen> createState() => _ProtectionTriageScreenState();
}

class _ProtectionTriageScreenState extends State<ProtectionTriageScreen> {
  late Map<String, String> _answers;
  int _step = 0;
  bool _showResults = false;

  @override
  void initState() {
    super.initState();
    _answers = Map<String, String>.from(
      widget.controller.protectionTriage?.answers ?? const {},
    );
    final questions = widget.controller.protectionTriageConfig?.questions ?? [];
    _showResults =
        questions.isNotEmpty &&
        questions.every((question) => _answers.containsKey(question.id));
    _step = _showResults
        ? questions.length - 1
        : questions.indexWhere(
            (question) => !_answers.containsKey(question.id),
          );
    if (_step < 0) _step = 0;
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.controller.protectionTriageConfig;
    if (config == null || config.questions.isEmpty || config.routes.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Protection check')),
        body: const Center(child: Text('Protection check is unavailable.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Protection check'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _showResults
                ? _buildResults(config)
                : _buildQuestion(config),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion(ProtectionTriageConfig config) {
    final question = config.questions[_step];
    final selected = _answers[question.id];
    final cs = Theme.of(context).colorScheme;

    return ListView(
      key: const ValueKey('triage-question'),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
      children: [
        _TriageHeader(
          eyebrow: 'QUICK PROTECTION CHECK',
          title: 'Find routes worth exploring',
          subtitle: 'A short guide to help you prepare for an IP conversation.',
        ),
        const SizedBox(height: 16),
        _ReviewNotice(),
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          color: cs.primaryContainer.withValues(alpha: 0.42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: cs.primary.withValues(alpha: 0.15)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'QUESTION ${_step + 1} OF ${config.questions.length}',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: cs.primary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                      ),
                    ),
                    Text(
                      '${((_step + 1) / config.questions.length * 100).round()}%',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / config.questions.length,
                    minHeight: 5,
                    backgroundColor: cs.surface.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  question.prompt,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800, height: 1.2),
                ),
                const SizedBox(height: 8),
                Text(
                  question.hint,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                for (final answer in TriageAnswer.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _AnswerTile(
                      answer: answer,
                      selected: selected == answer.value,
                      onTap: () =>
                          setState(() => _answers[question.id] = answer.value),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (_step > 0)
                      TextButton.icon(
                        onPressed: () => setState(() => _step--),
                        icon: const Icon(Icons.arrow_back, size: 17),
                        label: const Text('Back'),
                      ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: selected == null
                          ? null
                          : () => _continue(config),
                      icon: Icon(
                        _step == config.questions.length - 1
                            ? Icons.fact_check_outlined
                            : Icons.arrow_forward,
                        size: 18,
                      ),
                      label: Text(
                        _step == config.questions.length - 1
                            ? 'See my routes'
                            : 'Continue',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'You can go back and change an answer. Your responses stay on this device.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Future<void> _continue(ProtectionTriageConfig config) async {
    await widget.controller.saveProtectionTriage(_answers);
    if (!mounted) return;
    if (_step == config.questions.length - 1) {
      setState(() => _showResults = true);
    } else {
      setState(() => _step++);
    }
  }

  Widget _buildResults(ProtectionTriageConfig config) {
    final triage = ProtectionTriage.evaluate(config, _answers);
    final questionById = {
      for (final question in config.questions) question.id: question,
    };
    final routeById = {for (final route in config.routes) route.id: route};
    final disclosureValue = _answers['public_disclosure'];
    final hasSharedCreation = _answers['shared_creation'] == 'yes';

    return ListView(
      key: const ValueKey('triage-results'),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
      children: [
        _TriageHeader(
          eyebrow: 'YOUR QUICK CHECK',
          title: 'Routes to explore',
          subtitle: 'More than one route can apply. You can change your answers anytime.',
        ),
        const SizedBox(height: 14),
        _ReviewNotice(),
        const SizedBox(height: 14),
        for (final result in triage.results)
          if (routeById[result.routeId] case final route?)
            _RouteCard(
              route: route,
              result: result,
              questionById: questionById,
              onOpenAcademy: widget.onOpenAcademy,
            ),
        const SizedBox(height: 4),
        _NoticeCard(
          icon: Icons.campaign_outlined,
          title: config.disclosureWarning.title,
          body: config.disclosureWarning.body,
          emphasized: disclosureValue != 'no',
        ),
        if (hasSharedCreation) ...[
          const SizedBox(height: 10),
          _NoticeCard(
            icon: Icons.groups_2_outlined,
            title: 'Check contributions and ownership',
            body: config.ownershipNote.body,
          ),
        ],
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => setState(() {
            _showResults = false;
            _step = 0;
          }),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Review my answers'),
        ),
        const SizedBox(height: 8),
        const Text(
          'This is an educational guide, not legal advice or an opinion about novelty, patentability, or infringement.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, height: 1.4),
        ),
      ],
    );
  }
}

class _TriageHeader extends StatelessWidget {
  const _TriageHeader({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF211B4D), Color(0xFF5848B9), Color(0xFF376B82)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.route_outlined, color: Colors.white),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: const TextStyle(
                    color: Color(0xFFD7D0FF),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.83),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.auto_awesome, color: cs.tertiary.withValues(alpha: 0.9)),
        ],
      ),
    );
  }
}

class _ReviewNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4E5),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFFE8C994)),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.rate_review_outlined, size: 18, color: Color(0xFF865B1D)),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Legal guidance is not yet expert reviewed. Use this as a starting point and confirm next steps with an IP professional.',
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              color: Color(0xFF684817),
            ),
          ),
        ),
      ],
    ),
  );
}

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.answer,
    required this.selected,
    required this.onTap,
  });

  final TriageAnswer answer;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final icon = switch (answer) {
      TriageAnswer.yes => Icons.check_circle_outline,
      TriageAnswer.no => Icons.remove_circle_outline,
      TriageAnswer.notSure => Icons.help_outline,
    };
    return Material(
      color: selected ? cs.primaryContainer : cs.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? cs.primary : cs.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? cs.primary : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  answer.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (selected) Icon(Icons.check, size: 18, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({
    required this.route,
    required this.result,
    required this.questionById,
    required this.onOpenAcademy,
  });

  final TriageRoute route;
  final TriageRouteResult result;
  final Map<String, TriageQuestion> questionById;
  final VoidCallback onOpenAcademy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = switch (result.status) {
      TriageStatus.worthChecking => const Color(0xFF236C61),
      TriageStatus.probablyNot => cs.onSurfaceVariant,
      TriageStatus.unclear => const Color(0xFF8B621B),
    };
    final icon = switch (route.id) {
      'patent' => Icons.precision_manufacturing_outlined,
      'design' => Icons.design_services_outlined,
      'copyright' => Icons.draw_outlined,
      'trademark' => Icons.sell_outlined,
      _ => Icons.lock_outline,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 39,
                  height: 39,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    route.name,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    result.status.label,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(route.summary, style: const TextStyle(height: 1.35)),
            if (result.answerTrace.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'YOUR ANSWERS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              for (final entry in result.answerTrace.entries)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  '),
                      Expanded(
                        child: Text(
                          '${questionById[entry.key]?.prompt ?? entry.key} — ${_answerLabel(entry.value)}',
                          style: const TextStyle(fontSize: 12.5, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.58),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NEXT STEP',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    route.nextStep,
                    style: const TextStyle(fontSize: 12.5, height: 1.35),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.school_outlined, size: 17, color: cs.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Academy: ${route.academyLesson}',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(onPressed: onOpenAcademy, child: const Text('Open')),
              ],
            ),
            Text(
              'not yet expert reviewed',
              style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.icon,
    required this.title,
    required this.body,
    this.emphasized = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = emphasized ? const Color(0xFF9A5425) : cs.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: emphasized
            ? const Color(0xFFFFF0E5)
            : cs.secondaryContainer.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(body, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                const SizedBox(height: 5),
                Text(
                  'not yet expert reviewed',
                  style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _answerLabel(String value) => switch (value) {
  'yes' => 'Yes',
  'no' => 'No',
  _ => 'Not sure',
};
