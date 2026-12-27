import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';

/// Gamified offline IP Academy mini-LMS inspired by ip-clinic-cf.
///
/// Features: Progress ring, XP counter, 6 interactive modules
/// (Lessons → hands-on Activity: classify / order / search-builder → 4-Q Quiz)
/// and an IP Foundations Badge & Certificate unlock.
class AcademyScreen extends StatefulWidget {
  const AcademyScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<AcademyScreen> createState() => _AcademyScreenState();
}

class _AcademyScreenState extends State<AcademyScreen> {
  int? _activeModuleIdx;
  int _stepIdx = 0; // 0..lessons-1 = lessons, lessons = activity, lessons+1 = quiz, lessons+2 = done
  bool _showCert = false;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final modules = ctrl.academyModules;

    if (_showCert) {
      return _CertificateView(
        controller: ctrl,
        onBack: () => setState(() => _showCert = false),
      );
    }

    if (_activeModuleIdx != null && _activeModuleIdx! < modules.length) {
      final mod = modules[_activeModuleIdx!];
      return _ModulePlayer(
        controller: ctrl,
        module: mod,
        moduleIndex: _activeModuleIdx!,
        stepIdx: _stepIdx,
        onStepChanged: (i) => setState(() => _stepIdx = i),
        onBack: () => setState(() {
          _activeModuleIdx = null;
          _stepIdx = 0;
        }),
        onNextModule: () {
          if (_activeModuleIdx! + 1 < modules.length) {
            setState(() {
              _activeModuleIdx = _activeModuleIdx! + 1;
              _stepIdx = 0;
            });
          } else {
            setState(() {
              _activeModuleIdx = null;
              _showCert = true;
            });
          }
        },
        onOpenCert: () => setState(() {
          _activeModuleIdx = null;
          _showCert = true;
        }),
      );
    }

    final doneCount = ctrl.completedModules.length;
    final total = modules.isEmpty ? 6 : modules.length;
    final pct = doneCount / total;
    final allDone = modules.isNotEmpty && doneCount >= total;
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Gamified hero stats card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFF6B52E6), Color(0xFF2D49D6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: pct,
                      strokeWidth: 7,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                    Center(
                      child: Text(
                        '${(pct * 100).round()}%',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'IP Foundations Academy',
                      style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 16,
                      children: [
                        Text('${ctrl.academyXp} XP', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        Text('$doneCount / $total complete', style: const TextStyle(color: Colors.white70)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < modules.length; i++) ...[
          Builder(builder: (_) {
            final m = modules[i];
            final done = ctrl.completedModules.contains(m.id);
            final lessonsGot = (ctrl.academyLessonsDone[m.id]?.length ?? 0);
            final actGot = ctrl.academyActivitiesDone.contains(m.id) ? 1 : 0;
            final maxSteps = m.lessons.length + 2;
            final prog = ((lessonsGot + actGot + (done ? 1 : 0)) / maxSteps).clamp(0.0, 1.0);
            final bestQuiz = ctrl.academyBestQuiz[m.id];

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: done ? Colors.green : cs.outlineVariant),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() {
                  _activeModuleIdx = i;
                  _stepIdx = 0;
                }),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: (done ? Colors.green : cs.primary).withValues(alpha: 0.14),
                            foregroundColor: done ? Colors.green : cs.primary,
                            child: done
                                ? const Icon(Icons.check, size: 18)
                                : Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                Text(m.blurb, style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          Text(
                            done ? 'Review' : 'Start',
                            style: TextStyle(fontWeight: FontWeight.w700, color: done ? Colors.green : cs.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(value: prog, minHeight: 5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${m.mins} min • ${m.lessons.length} lessons • activity • quiz${bestQuiz != null ? ' • best $bestQuiz/${m.quiz.length}' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
        const SizedBox(height: 6),
        Card(
          elevation: 0,
          color: allDone ? Colors.green.withValues(alpha: 0.12) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: allDone ? Colors.green : cs.outlineVariant),
          ),
          child: ListTile(
            leading: Icon(Icons.workspace_premium, color: allDone ? Colors.green : cs.outline),
            title: const Text('IP Foundations Badge', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              allDone
                  ? 'Unlocked! Tap to view your completion badge.'
                  : 'Complete all $total modules to unlock (${total - doneCount} to go).',
            ),
            trailing: allDone
                ? FilledButton(
                    onPressed: () => setState(() => _showCert = true),
                    child: const Text('Claim'),
                  )
                : TextButton(
                    onPressed: () => ctrl.resetAcademyProgress(),
                    child: const Text('Reset'),
                  ),
          ),
        ),
      ],
    );
  }
}

class _ModulePlayer extends StatefulWidget {
  const _ModulePlayer({
    required this.controller,
    required this.module,
    required this.moduleIndex,
    required this.stepIdx,
    required this.onStepChanged,
    required this.onBack,
    required this.onNextModule,
    required this.onOpenCert,
  });

  final AppController controller;
  final AcademyModule module;
  final int moduleIndex;
  final int stepIdx;
  final ValueChanged<int> onStepChanged;
  final VoidCallback onBack;
  final VoidCallback onNextModule;
  final VoidCallback onOpenCert;

  @override
  State<_ModulePlayer> createState() => _ModulePlayerState();
}

class _ModulePlayerState extends State<_ModulePlayer> {
  // Classify activity state
  int _actIdx = 0;
  int? _actPicked;
  int _actRight = 0;

  // Order activity state
  List<String> _orderPool = [];
  List<String> _orderPicked = [];
  bool _orderChecked = false;

  // Builder activity state
  final _b0 = TextEditingController(text: 'irrigation scheduling, water management');
  final _b1 = TextEditingController(text: 'soil moisture sensor, soil water content');
  final _b2 = TextEditingController(text: 'smallholder farms, low-cost');
  String _builtQuery = '';

  // Quiz state
  int _qi = 0;
  int? _qPicked;
  int _qScore = 0;
  bool _qDone = false;

  @override
  void initState() {
    super.initState();
    _initOrderPool();
    _markLessonIfApplicable();
  }

  @override
  void didUpdateWidget(covariant _ModulePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.module.id != widget.module.id) {
      _actIdx = 0;
      _actPicked = null;
      _actRight = 0;
      _qi = 0;
      _qPicked = null;
      _qScore = 0;
      _qDone = false;
      _initOrderPool();
    }
    _markLessonIfApplicable();
  }

  void _initOrderPool() {
    _orderPool = List<String>.from(widget.module.activity.orderItems)..shuffle();
    _orderPicked = [];
    _orderChecked = false;
  }

  void _markLessonIfApplicable() {
    if (widget.stepIdx < widget.module.lessons.length) {
      widget.controller.completeAcademyLesson(widget.module.id, widget.stepIdx);
    }
  }

  @override
  void dispose() {
    _b0.dispose();
    _b1.dispose();
    _b2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    final totalSteps = m.lessons.length + 3; // lessons + activity + quiz + result
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('All modules'),
          ),
        ),
        Text('Module ${widget.moduleIndex + 1} • ${m.mins} min',
            style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700, fontSize: 12)),
        Text(m.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(
          children: List.generate(totalSteps, (i) {
            final active = i == widget.stepIdx;
            final past = i < widget.stepIdx;
            return Expanded(
              child: Container(
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: active || past ? cs.primary : cs.outlineVariant,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
        if (widget.stepIdx < m.lessons.length)
          _buildLesson(m.lessons[widget.stepIdx], m.lessons.length)
        else if (widget.stepIdx == m.lessons.length)
          _buildActivity(m)
        else if (widget.stepIdx == m.lessons.length + 1)
          _buildQuiz(m)
        else
          _buildResult(m),
      ],
    );
  }

  Widget _buildLesson(AcademyLesson l, int count) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lesson ${widget.stepIdx + 1} of $count (+10 XP)',
                style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 6),
            Text(l.heading, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final p in l.paragraphs) ...[
              Text(p, style: const TextStyle(fontSize: 14.5, height: 1.45)),
              const SizedBox(height: 8),
            ],
            for (final pt in l.points)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_outline, size: 17, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(pt, style: const TextStyle(fontSize: 13.5))),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (widget.stepIdx > 0)
                  OutlinedButton(
                    onPressed: () => widget.onStepChanged(widget.stepIdx - 1),
                    child: const Text('Back'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: () => widget.onStepChanged(widget.stepIdx + 1),
                  child: Text(widget.stepIdx == count - 1 ? 'Try the activity' : 'Next lesson'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivity(AcademyModule m) {
    final a = m.activity;
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Interactive Activity (+20 XP)',
                style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 4),
            Text(a.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(a.intro, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 14),
            if (a.type == 'classify') _buildClassify(m, a),
            if (a.type == 'order') _buildOrder(m, a),
            if (a.type == 'builder') _buildSearchBuilder(m),
          ],
        ),
      ),
    );
  }

  Widget _buildClassify(AcademyModule m, AcademyActivity a) {
    if (_actIdx >= a.classifyItems.length) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('You matched $_actRight of ${a.classifyItems.length}!',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => widget.onStepChanged(widget.stepIdx + 1),
            child: const Text('On to the quiz'),
          ),
        ],
      );
    }
    final it = a.classifyItems[_actIdx];
    final answered = _actPicked != null;
    final ok = _actPicked == it.answerIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${_actIdx + 1} / ${a.classifyItems.length}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(it.text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(a.options.length, (i) {
            final isRight = answered && i == it.answerIndex;
            final isWrong = answered && i == _actPicked && !ok;
            return ChoiceChip(
              label: Text(a.options[i]),
              selected: _actPicked == i,
              selectedColor: isWrong ? Colors.red.withValues(alpha: 0.2) : null,
              backgroundColor: isRight ? Colors.green.withValues(alpha: 0.2) : null,
              onSelected: answered
                  ? null
                  : (_) {
                      setState(() {
                        _actPicked = i;
                        if (i == it.answerIndex) _actRight += 1;
                      });
                    },
            );
          }),
        ),
        if (answered) ...[
          const SizedBox(height: 10),
          Text(
            '${ok ? "Right! " : "Not quite. "}${it.why}',
            style: TextStyle(color: ok ? Colors.green.shade800 : Colors.orange.shade900),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () {
              final next = _actIdx + 1;
              if (next >= a.classifyItems.length) {
                widget.controller.completeAcademyActivity(m.id);
              }
              setState(() {
                _actIdx = next;
                _actPicked = null;
              });
            },
            child: Text(_actIdx == a.classifyItems.length - 1 ? 'Finish activity' : 'Next'),
          ),
        ],
      ],
    );
  }

  Widget _buildOrder(AcademyModule m, AcademyActivity a) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Your sequence (tap to remove):', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        if (_orderPicked.isEmpty)
          const Text('Tap steps below in the right order.', style: TextStyle(fontStyle: FontStyle.italic)),
        for (var i = 0; i < _orderPicked.length; i++)
          ListTile(
            dense: true,
            leading: CircleAvatar(radius: 12, child: Text('${i + 1}', style: const TextStyle(fontSize: 11))),
            title: Text(_orderPicked[i]),
            tileColor: _orderChecked
                ? (_orderPicked[i] == a.orderItems[i]
                    ? Colors.green.withValues(alpha: 0.12)
                    : Colors.red.withValues(alpha: 0.12))
                : null,
            onTap: _orderChecked
                ? null
                : () => setState(() {
                      _orderPool.add(_orderPicked.removeAt(i));
                    }),
          ),
        const SizedBox(height: 10),
        if (!_orderChecked) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _orderPool
                .map(
                  (t) => ActionChip(
                    label: Text(t, style: const TextStyle(fontSize: 12)),
                    onPressed: () => setState(() {
                      _orderPool.remove(t);
                      _orderPicked.add(t);
                    }),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _orderPool.isNotEmpty
                ? null
                : () {
                    widget.controller.completeAcademyActivity(m.id);
                    setState(() => _orderChecked = true);
                  },
            child: const Text('Check order'),
          ),
        ] else ...[
          Text(a.why, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => widget.onStepChanged(widget.stepIdx + 1),
            child: const Text('On to the quiz'),
          ),
        ],
      ],
    );
  }

  Widget _buildSearchBuilder(AcademyModule m) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(controller: _b0, decoration: const InputDecoration(labelText: 'Problem synonyms', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        TextField(controller: _b1, decoration: const InputDecoration(labelText: 'Method synonyms', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        TextField(controller: _b2, decoration: const InputDecoration(labelText: 'Application synonyms', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () {
            final groups = [_b0.text, _b1.text, _b2.text]
                .map((s) => s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList())
                .where((g) => g.isNotEmpty)
                .map((g) {
                  final joined = g.map((w) => w.contains(' ') ? '"$w"' : w).join(' OR ');
                  return g.length > 1 ? '($joined)' : joined;
                })
                .join(' AND ');
            widget.controller.completeAcademyActivity(m.id);
            setState(() => _builtQuery = groups);
          },
          child: const Text('Build Boolean query'),
        ),
        if (_builtQuery.isNotEmpty) ...[
          const SizedBox(height: 10),
          SelectableText(_builtQuery, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          const SizedBox(height: 10),
          FilledButton.tonal(
            onPressed: () => widget.onStepChanged(widget.stepIdx + 1),
            child: const Text('On to the quiz'),
          ),
        ],
      ],
    );
  }

  Widget _buildQuiz(AcademyModule m) {
    final cs = Theme.of(context).colorScheme;
    if (_qDone) {
      final passed = _qScore >= widget.controller.academyPassScore;
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: passed ? Colors.green : Colors.orange),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text('$_qScore / ${m.quiz.length}',
                  style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                passed ? 'Module complete! Great work.' : 'Almost — you need ${widget.controller.academyPassScore} to pass.',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                children: [
                  OutlinedButton(
                    onPressed: () => setState(() {
                      _qi = 0;
                      _qPicked = null;
                      _qScore = 0;
                      _qDone = false;
                    }),
                    child: const Text('Retake quiz'),
                  ),
                  if (passed)
                    FilledButton(
                      onPressed: () => widget.onStepChanged(widget.stepIdx + 1),
                      child: const Text('Continue'),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final q = m.quiz[_qi];
    final answered = _qPicked != null;
    final ok = _qPicked == q.answerIndex;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quiz • Question ${_qi + 1} / ${m.quiz.length}',
                style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 8),
            Text(q.question, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            for (var i = 0; i < q.options.length; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.all(14),
                    backgroundColor: answered && i == q.answerIndex
                        ? Colors.green.withValues(alpha: 0.14)
                        : (answered && i == _qPicked && !ok
                            ? Colors.red.withValues(alpha: 0.14)
                            : null),
                  ),
                  onPressed: answered
                      ? null
                      : () => setState(() {
                            _qPicked = i;
                            if (i == q.answerIndex) _qScore += 1;
                          }),
                  child: Text(q.options[i]),
                ),
              ),
            if (answered) ...[
              Text('${ok ? "Correct! " : "Not quite. "}${q.why}',
                  style: TextStyle(color: ok ? Colors.green.shade800 : Colors.orange.shade900)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  if (_qi == m.quiz.length - 1) {
                    await widget.controller.recordAcademyQuiz(m.id, _qScore);
                    setState(() => _qDone = true);
                  } else {
                    setState(() {
                      _qi += 1;
                      _qPicked = null;
                    });
                  }
                },
                child: Text(_qi == m.quiz.length - 1 ? 'See my score' : 'Next question'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResult(AcademyModule m) {
    final allDone = widget.controller.completedModules.length >= widget.controller.academyModules.length;
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Icon(Icons.celebration, size: 48, color: Color(0xFF6B52E6)),
            const SizedBox(height: 8),
            Text('${m.title} complete!',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${widget.controller.academyXp} total XP earned'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: allDone ? widget.onOpenCert : widget.onNextModule,
              icon: const Icon(Icons.arrow_forward),
              label: Text(allDone ? 'Claim IP Foundations Badge' : 'Next module'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CertificateView extends StatefulWidget {
  const _CertificateView({required this.controller, required this.onBack});
  final AppController controller;
  final VoidCallback onBack;

  @override
  State<_CertificateView> createState() => _CertificateViewState();
}

class _CertificateViewState extends State<_CertificateView> {
  late final TextEditingController _name =
      TextEditingController(text: widget.controller.certificateName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final display = _name.text.trim().isEmpty ? 'Your Name' : _name.text.trim();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('All modules'),
          ),
        ),
        TextField(
          controller: _name,
          decoration: const InputDecoration(
            labelText: 'Full name for your badge',
            border: OutlineInputBorder(),
          ),
          onChanged: (v) {
            widget.controller.setCertificateName(v);
            setState(() {});
          },
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xFF0D1847), Color(0xFF6B52E6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              const Icon(Icons.workspace_premium, size: 64, color: Colors.amber),
              const SizedBox(height: 10),
              const Text('IP FOUNDATIONS',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
              const Text('CERTIFICATE OF COMPLETION',
                  style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 2)),
              const SizedBox(height: 14),
              Text(display,
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Text(
                '${widget.controller.academyXp} XP • 6/6 modules completed\nIssued locally by IP Clinic',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
