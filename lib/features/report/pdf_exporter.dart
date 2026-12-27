import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/guardrails/guardrails.dart';
import '../../core/research/research_client.dart';
import '../intake/idea_models.dart';
import '../pipeline/stage_definitions.dart';

/// Pure-Dart PDF exporter producing a structured IP Clinic report,
/// first-draft IP manuscript skeleton, and expert intake sheet.
class PdfExporter {
  static Future<String> saveReportPdf({
    required IdeaInput idea,
    required Map<String, StageResult> stageResults,
    required List<PaperRecord> retrievedPapers,
    required List<String> patentKeywords,
    required String manuscriptMarkdown,
  }) async {
    final pdf = pw.Document();
    final patentLinks = Guardrails.buildPatentSearchLinks(patentKeywords);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            'IP Clinic — Idea Assessment & Manuscript Draft',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.amber700),
              color: PdfColors.amber50,
            ),
            child: pw.Text(
              kMandatoryDisclaimer,
              style: const pw.TextStyle(fontSize: 9.5),
            ),
          ),
          pw.SizedBox(height: 16),
          _sectionTitle('1. Expert Intake Sheet'),
          _kv('Working title', idea.workingTitle),
          _kv('Kind of idea', idea.kind),
          _kv('Stage', idea.stage),
          _kv('Already public', idea.alreadyPublic),
          _kv('Disclosure dates', idea.disclosureDates),
          _kv('Problem', idea.problem),
          _kv('Solution', idea.solution),
          _kv('Applicant & supervisor', idea.applicantAndSupervisor),
          _kv('Co-inventors & collaborators', idea.coInventorsAndCollaborators),
          _kv('Coursework / employment / funding', idea.courseworkOrFunding),
          _kv('Resources & sponsors', idea.resourcesAndSponsors),
          _kv('Software & dataset licences', idea.softwareAndDatasetLicences),
          _kv('Help needed', idea.helpNeeded),
          pw.SizedBox(height: 14),
          _sectionTitle('2. Patent Search Links (Deterministic)'),
          ...patentLinks.entries.map(
            (e) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Text('${e.key}: ${e.value}', style: const pw.TextStyle(fontSize: 9)),
            ),
          ),
          if (retrievedPapers.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _sectionTitle('3. Retrieved Literature (OpenAlex / Crossref)'),
            ...retrievedPapers.map(
              (p) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text(
                  '• ${p.toCitationLine()}${p.verifiedByCrossref ? ' [Crossref verified]' : ''}',
                  style: const pw.TextStyle(fontSize: 9.5),
                ),
              ),
            ),
          ],
          pw.SizedBox(height: 14),
          _sectionTitle('4. First-Draft IP Manuscript (Provisional Disclosure Draft)'),
          pw.Text(
            manuscriptMarkdown,
            style: const pw.TextStyle(fontSize: 9.5, lineSpacing: 2),
          ),
          pw.SizedBox(height: 14),
          _sectionTitle('5. Eight-Stage Analysis Highlights'),
          for (final stage in kPipelineStages) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              'Stage ${stage.number}: ${stage.title}',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              _summarizeStageForPdf(stageResults[stage.id]),
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final safeTitle = idea.workingTitle
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final name = safeTitle.isEmpty ? 'ip_clinic_report' : safeTitle;
    final file = File('${dir.path}/${name}_draft.pdf');
    await file.writeAsBytes(await pdf.save(), flush: true);
    return file.path;
  }

  static pw.Widget _sectionTitle(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.teal900,
          ),
        ),
      );

  static pw.Widget _kv(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: pw.RichText(
          text: pw.TextSpan(
            style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.black),
            children: [
              pw.TextSpan(
                text: '$label: ',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.TextSpan(text: value.trim().isEmpty ? '(missing)' : value.trim()),
            ],
          ),
        ),
      );

  static String _summarizeStageForPdf(StageResult? res) {
    if (res == null || res.status == StageStatus.idle) return 'Not run yet.';
    if (res.status == StageStatus.failed) return 'Failed: ${res.error ?? 'Unknown error'}';
    final lines = <String>[];
    res.data.forEach((key, val) {
      if (key == 'disclaimer') return;
      if (val is String && val.trim().isNotEmpty) {
        lines.add('$key: $val');
      } else if (val is List && val.isNotEmpty) {
        lines.add('$key: ${val.take(6).map((e) => e is Map ? e.values.join(' — ') : e.toString()).join('; ')}');
      }
    });
    return lines.join('\n');
  }
}
