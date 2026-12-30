import 'dart:convert';

enum TriageAnswer { yes, no, notSure }

extension TriageAnswerValue on TriageAnswer {
  String get value => switch (this) {
    TriageAnswer.yes => 'yes',
    TriageAnswer.no => 'no',
    TriageAnswer.notSure => 'not_sure',
  };

  String get label => switch (this) {
    TriageAnswer.yes => 'Yes',
    TriageAnswer.no => 'No',
    TriageAnswer.notSure => 'Not sure',
  };
}

class TriageQuestion {
  const TriageQuestion({
    required this.id,
    required this.prompt,
    required this.hint,
    required this.source,
    required this.reviewed,
  });

  final String id;
  final String prompt;
  final String hint;
  final String source;
  final bool reviewed;

  factory TriageQuestion.fromJson(Map<String, dynamic> json) => TriageQuestion(
    id: json['id'] as String? ?? '',
    prompt: json['prompt'] as String? ?? '',
    hint: json['hint'] as String? ?? '',
    source: json['source'] as String? ?? '',
    reviewed: json['reviewed'] as bool? ?? false,
  );
}

enum TriageStatus { worthChecking, probablyNot, unclear }

extension TriageStatusLabel on TriageStatus {
  String get label => switch (this) {
    TriageStatus.worthChecking => 'Worth checking',
    TriageStatus.probablyNot => 'Probably not',
    TriageStatus.unclear => 'Unclear',
  };
}

class TriageRoute {
  const TriageRoute({
    required this.id,
    required this.name,
    required this.summary,
    required this.questionIds,
    required this.worthCheckingWhen,
    required this.probablyNotWhen,
    required this.nextStep,
    required this.academyModuleId,
    required this.academyLesson,
    required this.source,
    required this.reviewed,
  });

  final String id;
  final String name;
  final String summary;
  final List<String> questionIds;
  final Map<String, String> worthCheckingWhen;
  final Map<String, String> probablyNotWhen;
  final String nextStep;
  final String academyModuleId;
  final String academyLesson;
  final String source;
  final bool reviewed;

  factory TriageRoute.fromJson(Map<String, dynamic> json) => TriageRoute(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
    questionIds: List<String>.from(json['questionIds'] as List? ?? const []),
    worthCheckingWhen: _stringMap(json['worthCheckingWhen']),
    probablyNotWhen: _stringMap(json['probablyNotWhen']),
    nextStep: json['nextStep'] as String? ?? '',
    academyModuleId: json['academyModuleId'] as String? ?? '',
    academyLesson: json['academyLesson'] as String? ?? '',
    source: json['source'] as String? ?? '',
    reviewed: json['reviewed'] as bool? ?? false,
  );
}

class TriageNotice {
  const TriageNotice({
    required this.title,
    required this.body,
    required this.source,
    required this.reviewed,
  });

  final String title;
  final String body;
  final String source;
  final bool reviewed;

  factory TriageNotice.fromJson(Map<String, dynamic> json) => TriageNotice(
    title: json['title'] as String? ?? '',
    body: json['body'] as String? ?? '',
    source: json['source'] as String? ?? '',
    reviewed: json['reviewed'] as bool? ?? false,
  );
}

class ProtectionTriageConfig {
  const ProtectionTriageConfig({
    required this.version,
    required this.questions,
    required this.routes,
    required this.disclosureWarning,
    required this.ownershipNote,
  });

  final int version;
  final List<TriageQuestion> questions;
  final List<TriageRoute> routes;
  final TriageNotice disclosureWarning;
  final TriageNotice ownershipNote;

  factory ProtectionTriageConfig.fromJson(Map<String, dynamic> json) {
    final disclosure = Map<String, dynamic>.from(
      json['disclosureWarning'] as Map? ?? const {},
    );
    final ownership = Map<String, dynamic>.from(
      json['ownershipNote'] as Map? ?? const {},
    )..putIfAbsent('title', () => 'Ownership and contributions');
    return ProtectionTriageConfig(
      version: json['version'] as int? ?? 1,
      questions: (json['questions'] as List? ?? const [])
          .whereType<Map>()
          .map((m) => TriageQuestion.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      routes: (json['routes'] as List? ?? const [])
          .whereType<Map>()
          .map((m) => TriageRoute.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      disclosureWarning: TriageNotice.fromJson(disclosure),
      ownershipNote: TriageNotice.fromJson(ownership),
    );
  }

  factory ProtectionTriageConfig.fromText(String jsonText) =>
      ProtectionTriageConfig.fromJson(
        jsonDecode(jsonText) as Map<String, dynamic>,
      );
}

class TriageRouteResult {
  const TriageRouteResult({
    required this.routeId,
    required this.status,
    required this.answerTrace,
  });

  final String routeId;
  final TriageStatus status;
  final Map<String, String> answerTrace;

  Map<String, dynamic> toJson() => {
    'routeId': routeId,
    'status': status.name,
    'answerTrace': answerTrace,
  };

  factory TriageRouteResult.fromJson(Map<String, dynamic> json) =>
      TriageRouteResult(
        routeId: json['routeId'] as String? ?? '',
        status: TriageStatus.values.firstWhere(
          (status) => status.name == json['status'],
          orElse: () => TriageStatus.unclear,
        ),
        answerTrace: _stringMap(json['answerTrace']),
      );
}

class ProtectionTriage {
  const ProtectionTriage({
    required this.configVersion,
    required this.answers,
    required this.results,
  });

  final int configVersion;
  final Map<String, String> answers;
  final List<TriageRouteResult> results;

  factory ProtectionTriage.evaluate(
    ProtectionTriageConfig config,
    Map<String, String> answers,
  ) {
    final results = config.routes.map((route) {
      final status = _statusFor(route, answers);
      return TriageRouteResult(
        routeId: route.id,
        status: status,
        answerTrace: {
          for (final questionId in route.questionIds)
            if (answers.containsKey(questionId))
              questionId: answers[questionId]!,
        },
      );
    }).toList();
    return ProtectionTriage(
      configVersion: config.version,
      answers: Map.unmodifiable(answers),
      results: results,
    );
  }

  Map<String, dynamic> toJson() => {
    'configVersion': configVersion,
    'answers': answers,
    'results': results.map((result) => result.toJson()).toList(),
  };

  factory ProtectionTriage.fromJson(Map<String, dynamic> json) =>
      ProtectionTriage(
        configVersion: json['configVersion'] as int? ?? 1,
        answers: Map.unmodifiable(_stringMap(json['answers'])),
        results: (json['results'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (m) => TriageRouteResult.fromJson(Map<String, dynamic>.from(m)),
            )
            .toList(),
      );
}

TriageStatus _statusFor(TriageRoute route, Map<String, String> answers) {
  if (_matches(route.worthCheckingWhen, answers)) {
    return TriageStatus.worthChecking;
  }
  if (_matches(route.probablyNotWhen, answers)) {
    return TriageStatus.probablyNot;
  }
  return TriageStatus.unclear;
}

bool _matches(Map<String, String> conditions, Map<String, String> answers) =>
    conditions.isNotEmpty &&
    conditions.entries.every((entry) => answers[entry.key] == entry.value);

Map<String, String> _stringMap(dynamic value) {
  if (value is! Map) return const {};
  return value.map((key, value) => MapEntry(key.toString(), value.toString()));
}
