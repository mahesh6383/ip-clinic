import '../../core/guardrails/guardrails.dart';
import '../../core/research/research_client.dart';
import '../intake/idea_models.dart';
import '../pipeline/stage_definitions.dart';
import 'manuscript_formatter.dart';

class ReportFormatter {
  static String buildMarkdownReport({
    required IdeaInput idea,
    required Map<String, StageResult> stageResults,
    required List<String> patentKeywords,
    List<PaperRecord> retrievedPapers = const [],
  }) {
    final buf = StringBuffer()
      ..writeln('# IP Clinic Report, Manuscript Draft & Intake Sheet')
      ..writeln()
      ..writeln('> $kMandatoryDisclaimer')
      ..writeln()
      ..writeln(
        ManuscriptFormatter.buildDraft(
          idea: idea,
          stageResults: stageResults,
          retrievedPapers: retrievedPapers,
        ),
      )
      ..writeln()
      ..writeln('## Patent Search Links (built deterministically)')
      ..writeln();

    final links = Guardrails.buildPatentSearchLinks(patentKeywords);
    links.forEach((name, url) {
      buf.writeln('- **$name:** $url');
    });

    buf
      ..writeln()
      ..writeln('## Stage-by-Stage Analysis Summary');
    for (final stage in kPipelineStages) {
      final res = stageResults[stage.id];
      buf
        ..writeln()
        ..writeln('### ${stage.number}. ${stage.title}');
      if (res == null || res.status == StageStatus.idle) {
        buf.writeln('_Not run yet._');
      } else if (res.status == StageStatus.failed) {
        buf.writeln('_Failed: ${res.error ?? 'Unknown error'}_');
      } else {
        res.data.forEach((k, v) {
          if (k == 'disclaimer') return;
          if (v is String && v.trim().isNotEmpty) {
            buf.writeln('- **$k:** $v');
          } else if (v is List && v.isNotEmpty) {
            buf.writeln('- **$k:**');
            for (final item in v) {
              buf.writeln('  - ${item is Map ? item.values.join(' — ') : item}');
            }
          }
        });
      }
    }

    buf
      ..writeln()
      ..writeln('---')
      ..writeln(kMandatoryDisclaimer);
    return buf.toString();
  }
}
