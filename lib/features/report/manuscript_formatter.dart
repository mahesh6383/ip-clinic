import '../../core/guardrails/guardrails.dart';
import '../../core/research/research_client.dart';
import '../intake/idea_models.dart';

/// Builds a structured first-draft IP Manuscript / Provisional Disclosure Draft
/// from the user's idea, verified retrieved literature, and 8-stage outputs.
///
/// Strictly hedged: never asserts novelty, patentability, or non-infringement.
class ManuscriptFormatter {
  static String buildDraft({
    required IdeaInput idea,
    required Map<String, StageResult> stageResults,
    required List<PaperRecord> retrievedPapers,
  }) {
    final clarify = stageResults['clarify']?.data ?? const <String, dynamic>{};
    final priorArt = stageResults['priorart']?.data ?? const <String, dynamic>{};
    final risks = stageResults['risks']?.data ?? const <String, dynamic>{};
    final polish = stageResults['polish']?.data ?? const <String, dynamic>{};

    final title = _pick(polish['title'], idea.workingTitle, 'Untitled Invention Disclosure');
    final problem = _pick(clarify['problem'], idea.problem, '(Add problem statement before filing)');
    final solution = _pick(clarify['solution'], idea.solution, '(Add technical description before filing)');
    final techEffect = _pick(
      clarify['technical_effect'],
      polish['technical_effect'],
      '(Add measurable technical effect verified against a baseline)',
    );

    final buf = StringBuffer()
      ..writeln('# FIRST DRAFT: PROVISIONAL INVENTION DISCLOSURE / IP MANUSCRIPT')
      ..writeln()
      ..writeln('> $kMandatoryDisclaimer')
      ..writeln()
      ..writeln('## 1. Title of the Proposed Invention')
      ..writeln(title)
      ..writeln()
      ..writeln('## 2. Field of the Invention')
      ..writeln(
        'This disclosure relates generally to ${_fieldLabel(idea.kind)} solutions, '
        'specifically addressing the technical context described below.',
      )
      ..writeln()
      ..writeln('## 3. Background and Existing Context')
      ..writeln('Problem identified: $problem')
      ..writeln();

    if (retrievedPapers.isNotEmpty) {
      buf.writeln('Related published literature retrieved during review (verify relevance):');
      for (final p in retrievedPapers) {
        final badge = p.verifiedByCrossref ? ' [Crossref verified]' : '';
        buf.writeln('- ${p.toCitationLine()}$badge');
      }
      buf.writeln();
    } else if (idea.knownCloseWork.trim().isNotEmpty) {
      buf
        ..writeln('User-noted related work (verify citations before filing):')
        ..writeln('- ${idea.knownCloseWork.trim()}')
        ..writeln();
    } else {
      buf
        ..writeln('_No retrieved literature attached yet. Run Literature Search (Search mode) or add known close work._')
        ..writeln();
    }

    final whatToLookFor = _stringList(priorArt['look_for'] ?? priorArt['what_to_look_for']);
    if (whatToLookFor.isNotEmpty) {
      buf.writeln('Prior-art points to compare carefully:');
      for (final item in whatToLookFor) {
        buf.writeln('- $item');
      }
      buf.writeln();
    }

    buf
      ..writeln('## 4. Summary of the Proposed Solution')
      ..writeln(solution)
      ..writeln()
      ..writeln('## 5. Technical Effect to Verify')
      ..writeln(techEffect)
      ..writeln()
      ..writeln('## 6. Detailed Technical Description & Follow-Up Details');

    if (idea.followUpAnswers.isEmpty) {
      buf.writeln(
        '_Add step-by-step architecture, components, parameters, and experimental setup '
        'using the adaptive follow-up questions in the Build workspace._',
      );
    } else {
      idea.followUpAnswers.forEach((k, v) {
        if (v.trim().isNotEmpty) {
          buf.writeln('- **${k.replaceAll('_', ' ')}:** ${v.trim()}');
        }
      });
    }
    buf.writeln();

    buf.writeln('## 7. Candidate Distinguishing Aspects (for IP Counsel Review)');
    final candidateNew = _stringList(polish['what_may_be_new']);
    if (candidateNew.isNotEmpty) {
      for (final item in candidateNew) {
        buf.writeln('- $item');
      }
    } else {
      buf.writeln('- (Run Stage 8 "Polish" to populate candidate distinguishing features.)');
    }
    buf.writeln();

    buf.writeln('## 8. Potential Patentability Considerations (Section 3, Patents Act 1970)');
    final checklist = risks['section3'] ?? risks['section_3_checklist'];
    if (checklist is List && checklist.isNotEmpty) {
      for (final entry in checklist.whereType<Map>()) {
        final status = (entry['flag'] ?? entry['status'] ?? 'unclear').toString();
        final clause = (entry['id'] ?? entry['clause'] ?? '').toString();
        final label = (entry['label'] ?? '').toString();
        final reason = (entry['why'] ?? entry['reason'] ?? '').toString();
        if (status == 'possible' || status == 'unclear') {
          buf.writeln(
            '- **$clause (${status.toUpperCase()}):** ${label.isNotEmpty ? '$label — ' : ''}$reason',
          );
        }
      }
    } else {
      buf.writeln('- (Run Stage 6 "Risks & Section 3" to flag clauses to discuss with an IP professional.)');
    }
    buf.writeln();

    buf
      ..writeln('## 9. Public Disclosure Status & Ownership')
      ..writeln('- **Current stage:** ${idea.stage}')
      ..writeln('- **Already public:** ${idea.alreadyPublic}')
      ..writeln('- **Disclosure details/dates:** ${_orMissing(idea.disclosureDates)}')
      ..writeln('- **Applicant / Supervisor:** ${_orMissing(idea.applicantAndSupervisor)}')
      ..writeln('- **Co-inventors / Collaborators:** ${_orMissing(idea.coInventorsAndCollaborators)}')
      ..writeln('- **Coursework / Funding / Sponsors:** ${_orMissing('${idea.courseworkOrFunding} ${idea.resourcesAndSponsors}'.trim())}')
      ..writeln('- **Software / Dataset licences:** ${_orMissing(idea.softwareAndDatasetLicences)}')
      ..writeln()
      ..writeln('## 10. Items to Complete Before Filing')
      ..writeln(
        _stringList(polish['fill_before_filing'] ?? polish['before_filing_checklist']).isEmpty
            ? '- Confirm prior-art search, baseline test evidence, disclosure timeline, and contributor ownership with a registered patent agent.'
            : _stringList(polish['fill_before_filing'] ?? polish['before_filing_checklist']).map((e) => '- $e').join('\n'),
      )
      ..writeln()
      ..writeln('---')
      ..writeln(kMandatoryDisclaimer);

    return buf.toString();
  }

  static String _pick(dynamic first, dynamic second, String fallback) {
    final a = (first ?? '').toString().trim();
    if (a.isNotEmpty) return a;
    final b = (second ?? '').toString().trim();
    if (b.isNotEmpty) return b;
    return fallback;
  }

  static List<String> _stringList(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return [raw.trim()];
    }
    return const [];
  }

  static String _orMissing(String v) => v.trim().isEmpty ? '(missing — confirm before filing)' : v.trim();

  static String _fieldLabel(String kind) => switch (kind) {
        'device' => 'hardware and device engineering',
        'software_ai' => 'software and applied computing systems',
        'bio_chem_materials' => 'biotechnology, chemistry, and materials',
        'process' => 'industrial or laboratory process engineering',
        'product_design' => 'product and industrial design',
        _ => 'interdisciplinary innovation',
      };
}
