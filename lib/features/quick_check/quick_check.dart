import 'dart:convert';

import '../checklist/filing_checklist.dart';
import '../intake/idea_models.dart';

class Section3Clause {
  const Section3Clause({required this.id, required this.label, required this.signals});
  final String id;
  final String label;
  final List<String> signals;
}

class Section3Config {
  const Section3Config({required this.version, required this.source, required this.reviewed, required this.clauses});
  final int version;
  final String source;
  final bool reviewed;
  final List<Section3Clause> clauses;

  factory Section3Config.fromText(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    return Section3Config(
      version: json['version'] as int? ?? 1,
      source: json['source'] as String? ?? '',
      reviewed: json['reviewed'] as bool? ?? false,
      clauses: (json['clauses'] as List? ?? const []).whereType<Map>().map((raw) {
        final row = Map<String, dynamic>.from(raw);
        return Section3Clause(id: row['id'] as String? ?? '', label: row['label'] as String? ?? '', signals: List<String>.from(row['signals'] as List? ?? const []));
      }).toList(),
    );
  }
}

enum Section3Flag { possible, unclear }

class Section3Result {
  const Section3Result({required this.clause, required this.flag, required this.reason});
  final Section3Clause clause;
  final Section3Flag flag;
  final String reason;
}

class QuickCheckResult {
  const QuickCheckResult({required this.checklist, required this.section3, required this.configVersion, required this.source, required this.reviewed, required this.publicDisclosureWarning});
  final FilingChecklist checklist;
  final List<Section3Result> section3;
  final int configVersion;
  final String source;
  final bool reviewed;
  final bool publicDisclosureWarning;
}

class QuickCheckOrchestrator {
  const QuickCheckOrchestrator();

  QuickCheckResult run({required IdeaInput idea, required FilingChecklist checklist, required Section3Config config}) {
    final text = '${idea.workingTitle} ${idea.problem} ${idea.solution} ${idea.distinguishingFeatures}'.toLowerCase();
    final results = config.clauses.map((clause) {
      final matched = clause.signals.where((signal) => text.contains(signal.toLowerCase())).toList();
      return Section3Result(
        clause: clause,
        flag: matched.isEmpty ? Section3Flag.unclear : Section3Flag.possible,
        reason: matched.isEmpty
            ? 'No screening signal was found in the text checked; this remains unclear.'
            : 'The text checked includes “${matched.first}”. An expert should assess the full facts and the Act.',
      );
    }).toList();
    return QuickCheckResult(
      checklist: checklist,
      section3: results,
      configVersion: config.version,
      source: config.source,
      reviewed: config.reviewed && config.clauses.every((clause) => clause.signals.isNotEmpty),
      publicDisclosureWarning: idea.alreadyPublic == 'yes' || idea.alreadyPublic == 'partly' || idea.alreadyPublic == 'not_sure',
    );
  }
}
