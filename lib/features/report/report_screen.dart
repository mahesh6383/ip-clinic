import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/app_controller.dart';
import '../../core/guardrails/guardrails.dart';
import 'report_formatter.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final markdown = ReportFormatter.buildMarkdownReport(
      idea: controller.idea,
      stageResults: controller.stageResults,
      patentKeywords: controller.extractKeywordsForPatentLinks(),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.amber.withValues(alpha: 0.14),
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline),
                SizedBox(width: 10),
                Expanded(child: Text(kMandatoryDisclaimer)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: markdown));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied Markdown report to clipboard')),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy Markdown report'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              markdown,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            ),
          ),
        ),
      ],
    );
  }
}
