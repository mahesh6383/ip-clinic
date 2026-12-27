import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/app_controller.dart';
import '../../core/guardrails/guardrails.dart';
import 'manuscript_formatter.dart';
import 'report_formatter.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late final TextEditingController _applicant;
  late final TextEditingController _coInventors;
  late final TextEditingController _funding;
  late final TextEditingController _sponsors;
  late final TextEditingController _licences;
  late final TextEditingController _helpNeeded;
  bool _savingPdf = false;

  @override
  void initState() {
    super.initState();
    final i = widget.controller.idea;
    _applicant = TextEditingController(text: i.applicantAndSupervisor);
    _coInventors = TextEditingController(text: i.coInventorsAndCollaborators);
    _funding = TextEditingController(text: i.courseworkOrFunding);
    _sponsors = TextEditingController(text: i.resourcesAndSponsors);
    _licences = TextEditingController(text: i.softwareAndDatasetLicences);
    _helpNeeded = TextEditingController(text: i.helpNeeded);
  }

  @override
  void dispose() {
    for (final c in [_applicant, _coInventors, _funding, _sponsors, _licences, _helpNeeded]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _saveIntake() async {
    final i = widget.controller.idea
      ..applicantAndSupervisor = _applicant.text.trim()
      ..coInventorsAndCollaborators = _coInventors.text.trim()
      ..courseworkOrFunding = _funding.text.trim()
      ..resourcesAndSponsors = _sponsors.text.trim()
      ..softwareAndDatasetLicences = _licences.text.trim()
      ..helpNeeded = _helpNeeded.text.trim();
    await widget.controller.saveIdea(i);
  }

  Future<void> _exportPdf() async {
    setState(() => _savingPdf = true);
    try {
      final path = await widget.controller.exportPdf();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF saved to:\n$path'), duration: const Duration(seconds: 5)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF export failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _savingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final manuscript = ManuscriptFormatter.buildDraft(
      idea: ctrl.idea,
      stageResults: ctrl.stageResults,
      retrievedPapers: ctrl.retrievedPapers,
    );
    final reportMd = ReportFormatter.buildMarkdownReport(
      idea: ctrl.idea,
      stageResults: ctrl.stageResults,
      patentKeywords: ctrl.extractKeywordsForPatentLinks(),
      retrievedPapers: ctrl.retrievedPapers,
    );

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _savingPdf ? null : _exportPdf,
                  icon: _savingPdf
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(_savingPdf ? 'Creating PDF...' : 'Save PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: reportMd));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied full report Markdown')),
                    );
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy Markdown'),
                ),
              ],
            ),
          ),
          const TabBar(
            tabs: [
              Tab(text: 'Manuscript'),
              Tab(text: 'Full Report'),
              Tab(text: 'Intake Sheet'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _DocumentView(text: manuscript),
                _DocumentView(text: reportMd),
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Complete these details before handing your disclosure draft to an IP office or patent agent.',
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    _field(_applicant, 'Applicant and supervisor'),
                    _field(_coInventors, 'Co-inventors and external collaborators'),
                    _field(_funding, 'Links to coursework, employment or funding'),
                    _field(_sponsors, 'Organisation resources and sponsors'),
                    _field(_licences, 'Software and datasets with licences'),
                    _field(_helpNeeded, 'Help needed'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          maxLines: 2,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          onChanged: (_) => _saveIntake(),
        ),
      );
}

class _DocumentView extends StatelessWidget {
  const _DocumentView({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 18),
              SizedBox(width: 8),
              Expanded(child: Text(kMandatoryDisclaimer, style: TextStyle(fontSize: 12))),
            ],
          ),
        ),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              text,
              style: const TextStyle(fontSize: 13.5, height: 1.45),
            ),
          ),
        ),
      ],
    );
  }
}
