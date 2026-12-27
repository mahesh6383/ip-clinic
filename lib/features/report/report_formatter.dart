import 'dart:convert';

import '../../core/guardrails/guardrails.dart';
import '../intake/idea_models.dart';
import '../pipeline/stage_definitions.dart';

class ReportFormatter {
  static String buildMarkdownReport({
    required IdeaInput idea,
    required Map<String, StageResult> stageResults,
    required List<String> patentKeywords,
  }) {
    final buf = StringBuffer()
      ..writeln('# IP Clinic Report & Intake Sheet')
      ..writeln()
      ..writeln('> $kMandatoryDisclaimer')
      ..writeln()
      ..writeln('## Idea Intake Summary')
      ..writeln('- **Working title:** ${_orMissing(idea.workingTitle)}')
      ..writeln('- **Kind:** ${idea.kind}')
      ..writeln('- **Stage:** ${idea.stage}')
      ..writeln('- **Already public:** ${idea.alreadyPublic}')
      ..writeln('- **Disclosure dates:** ${_orMissing(idea.disclosureDates)}')
      ..writeln('- **Problem:** ${_orMissing(idea.problem)}')
      ..writeln('- **Solution:** ${_orMissing(idea.solution)}')
      ..writeln('- **Applicant & supervisor:** ${_orMissing(idea.applicantAndSupervisor)}')
      ..writeln('- **Co-inventors & collaborators:** ${_orMissing(idea.coInventorsAndCollaborators)}')
      ..writeln('- **Coursework / employment / funding:** ${_orMissing(idea.courseworkOrFunding)}')
      ..writeln('- **Resources & sponsors:** ${_orMissing(idea.resourcesAndSponsors)}')
      ..writeln('- **Software & dataset licences:** ${_orMissing(idea.softwareAndDatasetLicences)}')
      ..writeln('- **Help needed:** ${_orMissing(idea.helpNeeded)}')
      ..writeln();

    final links = Guardrails.buildPatentSearchLinks(patentKeywords);
    buf
      ..writeln('## Patent Search Links (built deterministically)')
      ..writeln();
    links.forEach((name, url) {
      buf.writeln('- **$name:** $url');
    });
    buf.writeln();

    buf.writeln('## Eight-Stage Analysis');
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
        if (res.warnings.isNotEmpty) {
          buf.writeln('**Guardrail notes:**');
          for (final w in res.warnings) {
            buf.writeln('- $w');
          }
          buf.writeln();
        }
        buf.writeln('```json');
        buf.writeln(const JsonEncoder.withIndent('  ').convert(res.data));
        buf.writeln('```');
      }
    }

    buf
      ..writeln()
      ..writeln('---')
      ..writeln(kMandatoryDisclaimer);
    return buf.toString();
  }

  static String _orMissing(String v) => v.trim().isEmpty ? '(missing)' : v.trim();
}
