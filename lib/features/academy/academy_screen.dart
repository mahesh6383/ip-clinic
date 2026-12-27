import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';

class AcademyScreen extends StatelessWidget {
  const AcademyScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final modules = controller.academyModules;
    final done = controller.completedModules.length;
    final allDone = modules.isNotEmpty && done >= modules.length;

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Modules (6)'),
              Tab(text: 'Glossary'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: ListTile(
                        leading: Icon(
                          allDone ? Icons.verified : Icons.school,
                          color: allDone ? Colors.green : null,
                        ),
                        title: Text(
                          allDone
                              ? 'Badge earned: IP Basics Complete!'
                              : 'Progress: $done / ${modules.length} modules completed',
                        ),
                        subtitle: const Text(
                          'Draft offline content — every module is marked "needs expert review".',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...modules.map((m) {
                      final isDone = controller.completedModules.contains(m.id);
                      return Card(
                        child: ExpansionTile(
                          leading: Icon(
                            isDone ? Icons.check_circle : Icons.menu_book,
                            color: isDone ? Colors.green : null,
                          ),
                          title: Text(m.title),
                          subtitle: Text('${m.summary}\nStatus: ${m.status}'),
                          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          children: [
                            ...m.content.map(
                              (p) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(p),
                                ),
                              ),
                            ),
                            if (m.quiz.isNotEmpty) ...[
                              const Divider(),
                              _QuizBlock(
                                item: m.quiz.first,
                                onPassed: () => controller.markModuleCompleted(m.id),
                              ),
                            ] else
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.tonal(
                                  onPressed: () => controller.markModuleCompleted(m.id),
                                  child: Text(isDone ? 'Completed' : 'Mark complete'),
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
                ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: controller.glossary.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final g = controller.glossary[index];
                    return ListTile(
                      title: Text(g.term, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(g.definition),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizBlock extends StatefulWidget {
  const _QuizBlock({required this.item, required this.onPassed});
  final AcademyQuizItem item;
  final VoidCallback onPassed;

  @override
  State<_QuizBlock> createState() => _QuizBlockState();
}

class _QuizBlockState extends State<_QuizBlock> {
  int? _selected;
  String? _feedback;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick check: ${widget.item.question}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        ...List.generate(widget.item.options.length, (i) {
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              _selected == i ? Icons.radio_button_checked : Icons.radio_button_off,
            ),
            title: Text(widget.item.options[i]),
            onTap: () => setState(() => _selected = i),
          );
        }),
        Row(
          children: [
            FilledButton.tonal(
              onPressed: _selected == null
                  ? null
                  : () {
                      if (_selected == widget.item.answerIndex) {
                        setState(() => _feedback = 'Correct! Module marked complete.');
                        widget.onPassed();
                      } else {
                        setState(() => _feedback = 'Not quite — try another option.');
                      }
                    },
              child: const Text('Check answer'),
            ),
            if (_feedback != null) ...[
              const SizedBox(width: 12),
              Expanded(child: Text(_feedback!)),
            ],
          ],
        ),
      ],
    );
  }
}
