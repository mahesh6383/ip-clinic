import 'package:flutter/foundation.dart';

class FollowUpQuestion {
  const FollowUpQuestion({required this.id, required this.prompt});
  final String id;
  final String prompt;
}

class IdeaInput {
  IdeaInput({
    this.kind = 'software_ai',
    this.workingTitle = '',
    this.problem = '',
    this.solution = '',
    this.stage = 'idea',
    this.alreadyPublic = 'no',
    this.disclosureDates = '',
    this.knownCloseWork = '',
    Map<String, String>? followUpAnswers,
    this.applicantAndSupervisor = '',
    this.coInventorsAndCollaborators = '',
    this.courseworkOrFunding = '',
    this.resourcesAndSponsors = '',
    this.softwareAndDatasetLicences = '',
    this.distinguishingFeatures = '',
    this.ownershipNotes = '',
    this.evidenceAndTests = '',
    this.searchesDone = '',
    this.helpNeeded = '',
  }) : followUpAnswers = followUpAnswers ?? {};

  String kind;
  String workingTitle;
  String problem;
  String solution;
  String stage;
  String alreadyPublic;
  String disclosureDates;
  String knownCloseWork;
  Map<String, String> followUpAnswers;

  // Intake sheet fields
  String applicantAndSupervisor;
  String coInventorsAndCollaborators;
  String courseworkOrFunding;
  String resourcesAndSponsors;
  String softwareAndDatasetLicences;
  String distinguishingFeatures;
  String ownershipNotes;
  String evidenceAndTests;
  String searchesDone;
  String helpNeeded;

  String toPromptText() {
    final buf = StringBuffer()
      ..writeln('Kind: $kind')
      ..writeln('Working title: $workingTitle')
      ..writeln('Problem and who has it: $problem')
      ..writeln('Proposed solution: $solution')
      ..writeln('Stage: $stage')
      ..writeln('Already public: $alreadyPublic');
    if (disclosureDates.trim().isNotEmpty) {
      buf.writeln('Public disclosure dates: $disclosureDates');
    }
    if (knownCloseWork.trim().isNotEmpty) {
      buf.writeln('Close work already known: $knownCloseWork');
    }
    if (followUpAnswers.isNotEmpty) {
      buf.writeln('Follow-up answers:');
      followUpAnswers.forEach((k, v) {
        if (v.trim().isNotEmpty) buf.writeln('- $k: $v');
      });
    }
    return buf.toString();
  }

  List<String> get allowedReferences => knownCloseWork
      .split(RegExp(r'[\n,;]+'))
      .map((s) => s.trim())
      .where((s) => s.length >= 6)
      .toList();

  Map<String, dynamic> toJson() => {
        'kind': kind,
        'workingTitle': workingTitle,
        'problem': problem,
        'solution': solution,
        'stage': stage,
        'alreadyPublic': alreadyPublic,
        'disclosureDates': disclosureDates,
        'knownCloseWork': knownCloseWork,
        'followUpAnswers': followUpAnswers,
        'applicantAndSupervisor': applicantAndSupervisor,
        'coInventorsAndCollaborators': coInventorsAndCollaborators,
        'courseworkOrFunding': courseworkOrFunding,
        'resourcesAndSponsors': resourcesAndSponsors,
        'softwareAndDatasetLicences': softwareAndDatasetLicences,
        'distinguishingFeatures': distinguishingFeatures,
        'ownershipNotes': ownershipNotes,
        'evidenceAndTests': evidenceAndTests,
        'searchesDone': searchesDone,
        'helpNeeded': helpNeeded,
      };

  factory IdeaInput.fromJson(Map<String, dynamic> json) => IdeaInput(
        kind: json['kind'] as String? ?? 'software_ai',
        workingTitle: json['workingTitle'] as String? ?? '',
        problem: json['problem'] as String? ?? '',
        solution: json['solution'] as String? ?? '',
        stage: json['stage'] as String? ?? 'idea',
        alreadyPublic: json['alreadyPublic'] as String? ?? 'no',
        disclosureDates: json['disclosureDates'] as String? ?? '',
        knownCloseWork: json['knownCloseWork'] as String? ?? '',
        followUpAnswers: Map<String, String>.from(
          json['followUpAnswers'] as Map? ?? const {},
        ),
        applicantAndSupervisor: json['applicantAndSupervisor'] as String? ?? '',
        coInventorsAndCollaborators:
            json['coInventorsAndCollaborators'] as String? ?? '',
        courseworkOrFunding: json['courseworkOrFunding'] as String? ?? '',
        resourcesAndSponsors: json['resourcesAndSponsors'] as String? ?? '',
        softwareAndDatasetLicences:
            json['softwareAndDatasetLicences'] as String? ?? '',
        distinguishingFeatures:
            json['distinguishingFeatures'] as String? ?? '',
        ownershipNotes: json['ownershipNotes'] as String? ?? '',
        evidenceAndTests: json['evidenceAndTests'] as String? ?? '',
        searchesDone: json['searchesDone'] as String? ?? '',
        helpNeeded: json['helpNeeded'] as String? ?? '',
      );
}

enum StageStatus { idle, running, done, failed }

@immutable
class StageResult {
  const StageResult({
    required this.stageId,
    required this.status,
    this.data = const {},
    this.warnings = const [],
    this.error,
    this.retried = false,
    this.elapsedMs = 0,
    this.tokensPerSecond = 0,
    this.isFake = false,
    this.editedByUser = false,
  });

  final String stageId;
  final StageStatus status;
  final Map<String, dynamic> data;
  final List<String> warnings;
  final String? error;
  final bool retried;
  final int elapsedMs;
  final double tokensPerSecond;
  final bool isFake;
  final bool editedByUser;

  Map<String, dynamic> toJson() => {
        'stageId': stageId,
        'status': status.name,
        'data': data,
        'warnings': warnings,
        'error': error,
        'retried': retried,
        'elapsedMs': elapsedMs,
        'tokensPerSecond': tokensPerSecond,
        'isFake': isFake,
        'editedByUser': editedByUser,
      };

  factory StageResult.fromJson(Map<String, dynamic> json) => StageResult(
        stageId: json['stageId'] as String? ?? '',
        status: StageStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => StageStatus.idle,
        ),
        data: Map<String, dynamic>.from(json['data'] as Map? ?? const {}),
        warnings: List<String>.from(json['warnings'] as List? ?? const []),
        error: json['error'] as String?,
        retried: json['retried'] as bool? ?? false,
        elapsedMs: json['elapsedMs'] as int? ?? 0,
        tokensPerSecond: (json['tokensPerSecond'] as num?)?.toDouble() ?? 0.0,
        isFake: json['isFake'] as bool? ?? false,
        editedByUser: json['editedByUser'] as bool? ?? false,
      );
}

/// 5 invented campus ideas for Phase 0 benchmarking and quick demo trials.
List<IdeaInput> buildSampleIdeas() => [
      IdeaInput(
        kind: 'device',
        workingTitle: 'Solar-Powered Grain Moisture Indicator',
        problem: 'Small hostel/campus agri labs lack low-cost grain moisture checks during monsoon.',
        solution: 'Passive capacitive probe powered by a small solar strip with color LED thresholds.',
        stage: 'prototype',
        alreadyPublic: 'no',
      ),
      IdeaInput(
        kind: 'software_ai',
        workingTitle: 'Offline Lecture Slide Summarizer',
        problem: 'Students with limited internet want quick structured notes from PDF slides.',
        solution: 'Local-only PDF chunker that creates key-term flashcards on a phone.',
        stage: 'designing',
        alreadyPublic: 'partly',
        disclosureDates: 'Shown at department demo day, 2026-10-14',
      ),
      IdeaInput(
        kind: 'bio_chem_materials',
        workingTitle: 'Starch-Based Biodegradable Lab Tray',
        problem: 'Single-use plastic trays create waste in undergraduate teaching labs.',
        solution: 'Molded tray using agricultural starch waste with water-resistant coating.',
        stage: 'tested',
        alreadyPublic: 'no',
      ),
      IdeaInput(
        kind: 'process',
        workingTitle: 'Two-Step Rainwater Pre-Filter Flush',
        problem: 'Roof rainwater filters clog quickly during first seasonal rain.',
        solution: 'Gravity-balanced diverter flap that flushes initial runoff before filtering.',
        stage: 'prototype',
        alreadyPublic: 'no',
      ),
      IdeaInput(
        kind: 'product_design',
        workingTitle: 'Foldable Magnetic Cable Dock for Lab Benches',
        problem: 'Oscilloscope and USB cables tangle across shared student workbenches.',
        solution: 'Modular hinged silicone dock with removable magnetic clips.',
        stage: 'idea',
        alreadyPublic: 'not_sure',
      ),
    ];
