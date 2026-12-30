import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../checklist/filing_checklist.dart';
import '../triage/protection_triage.dart';
import 'quick_check.dart';

class QuickCheckScreen extends StatelessWidget {
  const QuickCheckScreen({super.key, required this.controller, required this.onOpenTriage, required this.onOpenReport});
  final AppController controller;
  final VoidCallback onOpenTriage;
  final VoidCallback onOpenReport;

  Future<void> _exportHandoff(BuildContext context) async {
    final passphrase = TextEditingController();
    var showLengthError = false;
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
      title: const Text('Continue on desktop'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Create a password-encrypted .ipclinic file. Keep the password separate; it cannot be recovered.'),
        const SizedBox(height: 12),
        TextField(controller: passphrase, obscureText: true, onChanged: (_) => setDialogState(() {}), decoration: InputDecoration(labelText: 'Create passphrase', helperText: showLengthError ? 'Use at least 10 characters.' : 'At least 10 characters')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')), FilledButton(onPressed: () { if (passphrase.text.trim().length < 10) { setDialogState(() => showLengthError = true); } else { Navigator.pop(dialogContext, true); } }, child: const Text('Choose save location'))],
    )));
    if (confirmed == true) {
      try {
        final saved = await controller.exportProjectHandoff(passphrase.text);
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(saved ? 'Encrypted handoff saved.' : 'Export cancelled.')));
      } catch (_) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Export could not be created. Check the passphrase and try again.')));
      }
    }
    passphrase.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final result = controller.quickCheckResult;
    if (result == null) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.bolt, size: 42), const SizedBox(height: 12),
        const Text('Your on-device quick check', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8), const Text('A short local screening of protection routes, file completeness, and Section 3 signals. It works without AI or a network connection.', textAlign: TextAlign.center),
        const SizedBox(height: 20), FilledButton.icon(onPressed: controller.runQuickCheck, icon: const Icon(Icons.play_arrow), label: const Text('Run quick check')),
      ])));
    }
    final triage = controller.protectionTriage;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Quick check', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4), const Text('Runs on this device. Not a legal opinion.'),
      const SizedBox(height: 16),
      _Card(title: 'Protection routes', trailing: TextButton(onPressed: onOpenTriage, child: Text(triage == null ? 'Answer questions' : 'Review answers')), child: triage == null
          ? const Text('Answer the short protection questions to see routes such as patent, design, copyright, trademark, and confidential know-how.')
          : Column(children: controller.protectionTriageConfig?.routes.map((route) {
              final match = triage.results.where((r) => r.routeId == route.id);
              final status = match.isEmpty ? TriageStatus.unclear : match.first.status;
              return ListTile(contentPadding: EdgeInsets.zero, title: Text(route.name), subtitle: Text('${status.label}${route.reviewed ? '' : ' · not yet expert reviewed'}\nNext: ${route.nextStep}'), isThreeLine: true);
            }).toList() ?? const [])),
      if (result.publicDisclosureWarning) _Card(title: 'Public disclosure needs attention', child: Text(controller.protectionTriageConfig?.disclosureWarning.body ?? 'Record what was shared and when, and speak with an IP professional promptly.')),
      _Card(title: 'File completeness', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${result.checklist.completeCount} of ${result.checklist.items.length} items complete', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8), LinearProgressIndicator(value: result.checklist.completion),
        ...result.checklist.items.map((item) => ListTile(contentPadding: EdgeInsets.zero, title: Text(item.title), subtitle: Text(item.detail), trailing: Text(item.status.label, textAlign: TextAlign.end))),
      ])),
      _Card(title: 'Section 3 screening', child: Column(children: [
        const Text('A keyword screen only. “Not found” is not a conclusion; each item remains for expert assessment.'),
        ...result.section3.map((item) => ListTile(contentPadding: EdgeInsets.zero, title: Text('${item.clause.id} · ${item.clause.label}'), subtitle: Text(item.reason), trailing: Text(item.flag == Section3Flag.possible ? 'Possible signal' : 'Unclear'))),
        Text('Source: ${result.source}\n${result.reviewed ? '' : 'not yet expert reviewed'}', style: Theme.of(context).textTheme.bodySmall),
      ])),
      _Card(title: 'Optional local AI draft', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Uses the model already loaded on this device. One short request; it is optional and is not needed for this report.'),
        const SizedBox(height: 8),
        if (controller.quickAssistStatus.isNotEmpty) Text(controller.quickAssistStatus),
        if (controller.quickAssistText.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: SelectableText(controller.quickAssistText)),
        const SizedBox(height: 8),
        FilledButton.tonal(onPressed: controller.isQuickAssistRunning || controller.quickAssistAttempted ? null : controller.runQuickAssist, child: Text(controller.isQuickAssistRunning ? 'Generating…' : 'Draft a short summary')),
      ])),
      const SizedBox(height: 8), FilledButton.icon(onPressed: onOpenReport, icon: const Icon(Icons.description_outlined), label: const Text('Open report')),
      const SizedBox(height: 8), OutlinedButton.icon(onPressed: () => _exportHandoff(context), icon: const Icon(Icons.lock_outline), label: const Text('Continue on desktop')),
    ]);
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child, this.trailing});
  final String title;
  final Widget child;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Card(margin: const EdgeInsets.only(bottom: 14), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))), ?trailing]), const SizedBox(height: 8), child])));
}
