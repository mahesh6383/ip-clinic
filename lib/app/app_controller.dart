import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/egress/egress_gate.dart';
import '../core/guardrails/guardrails.dart';
import '../core/llm/fake_llm_engine.dart';
import '../core/llm/litert_lm_engine.dart';
import '../core/llm/llm_engine.dart';
import '../core/llm/model_manifest.dart';
import '../core/storage/app_store.dart';
import '../features/intake/idea_models.dart';
import '../features/pipeline/stage_definitions.dart';

class AcademyQuizItem {
  const AcademyQuizItem({
    required this.question,
    required this.options,
    required this.answerIndex,
  });
  final String question;
  final List<String> options;
  final int answerIndex;
}

class AcademyModule {
  const AcademyModule({
    required this.id,
    required this.title,
    required this.status,
    required this.summary,
    required this.content,
    required this.quiz,
  });
  final String id;
  final String title;
  final String status;
  final String summary;
  final List<String> content;
  final List<AcademyQuizItem> quiz;
}

class GlossaryEntry {
  const GlossaryEntry({required this.term, required this.definition});
  final String term;
  final String definition;
}

class AppController extends ChangeNotifier {
  AppController({
    required this.store,
    required this.egressGate,
    LlmEngine? llmEngine,
  }) : _llmEngine = llmEngine ?? FakeLlmEngine();

  final AppStore store;
  final EgressGate egressGate;
  LlmEngine _llmEngine;

  LlmEngine get llmEngine => _llmEngine;
  ModelSpec selectedModelSpec = ModelCatalog.gemma4E2b;
  LlmBackend selectedBackend = LlmBackend.auto;
  String modelLoadStatus = 'Preview (simulated) — load a local .litertlm file in Settings for real inference.';
  bool isModelLoading = false;

  IdeaInput idea = IdeaInput();
  Map<String, String> kindLabels = {};
  Map<String, List<FollowUpQuestion>> questionsByKind = {};
  Map<String, StageResult> stageResults = {};
  List<AcademyModule> academyModules = [];
  List<GlossaryEntry> glossary = [];
  Set<String> completedModules = {};

  bool isRunningAll = false;
  int _sampleIdeaIndex = 0;

  Future<void> initialize() async {
    egressGate.mode = store.privacyMode;
    final storedIdea = store.activeIdea;
    if (storedIdea != null) {
      idea = IdeaInput.fromJson(storedIdea);
    }
    final storedResults = store.stageResults;
    stageResults = storedResults.map(
      (k, v) => MapEntry(k, StageResult.fromJson(Map<String, dynamic>.from(v as Map))),
    );
    completedModules = store.completedAcademyModules.toSet();

    await _loadBundledConfigs();
    notifyListeners();
  }

  Future<void> _loadBundledConfigs() async {
    try {
      final qRaw = await rootBundle.loadString('assets/config/follow_up_questions.json');
      final qJson = jsonDecode(qRaw) as Map<String, dynamic>;
      final kinds = qJson['kinds'] as Map<String, dynamic>? ?? {};
      final labels = <String, String>{};
      final map = <String, List<FollowUpQuestion>>{};
      kinds.forEach((key, val) {
        final obj = val as Map<String, dynamic>;
        labels[key] = obj['label'] as String? ?? key;
        final qs = (obj['questions'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (m) => FollowUpQuestion(
                id: m['id'] as String? ?? '',
                prompt: m['prompt'] as String? ?? '',
              ),
            )
            .toList();
        map[key] = qs;
      });
      kindLabels = labels;
      questionsByKind = map;
    } catch (_) {
      // Keep empty fallback in pure unit tests without asset bundle.
    }

    try {
      final aRaw = await rootBundle.loadString('assets/academy/academy_modules.json');
      final aJson = jsonDecode(aRaw) as Map<String, dynamic>;
      academyModules = (aJson['modules'] as List? ?? const [])
          .whereType<Map>()
          .map((m) {
            final quiz = (m['quiz'] as List? ?? const [])
                .whereType<Map>()
                .map(
                  (q) => AcademyQuizItem(
                    question: q['question'] as String? ?? '',
                    options: List<String>.from(q['options'] as List? ?? const []),
                    answerIndex: q['answerIndex'] as int? ?? 0,
                  ),
                )
                .toList();
            return AcademyModule(
              id: m['id'] as String? ?? '',
              title: m['title'] as String? ?? '',
              status: m['status'] as String? ?? 'needs expert review',
              summary: m['summary'] as String? ?? '',
              content: List<String>.from(m['content'] as List? ?? const []),
              quiz: quiz,
            );
          })
          .toList();
      glossary = (aJson['glossary'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (g) => GlossaryEntry(
              term: g['term'] as String? ?? '',
              definition: g['definition'] as String? ?? '',
            ),
          )
          .toList();
    } catch (_) {
      // Ignore in pure unit tests without asset bundle.
    }
  }

  Future<void> setPrivacyMode(PrivacyMode mode) async {
    egressGate.mode = mode;
    await store.setPrivacyMode(mode);
    notifyListeners();
  }

  Future<void> saveIdea(IdeaInput updated) async {
    idea = updated;
    await store.setActiveIdea(idea.toJson());
    notifyListeners();
  }

  Future<void> loadNextSampleIdea() async {
    final samples = buildSampleIdeas();
    final sample = samples[_sampleIdeaIndex % samples.length];
    _sampleIdeaIndex += 1;
    await saveIdea(sample);
  }

  Future<void> usePreviewEngine() async {
    await _llmEngine.unload();
    _llmEngine = FakeLlmEngine();
    await _llmEngine.loadModel(spec: selectedModelSpec, localFilePath: 'preview');
    modelLoadStatus = 'Preview (simulated) active — no model file required.';
    notifyListeners();
  }

  Future<void> loadLocalLiteRtModel(String filePath) async {
    isModelLoading = true;
    modelLoadStatus = 'Loading ${selectedModelSpec.name} from local storage...';
    notifyListeners();
    try {
      await _llmEngine.unload();
      final realEngine = LiteRtLmEngine();
      await realEngine.loadModel(
        spec: selectedModelSpec,
        localFilePath: filePath.trim(),
        backend: selectedBackend,
      );
      _llmEngine = realEngine;
      await store.setSavedModelPath(filePath.trim());
      final secs = (realEngine.lastLoadDuration?.inMilliseconds ?? 0) / 1000.0;
      modelLoadStatus =
          'Loaded ${selectedModelSpec.name} (${selectedBackend.name}) in ${secs.toStringAsFixed(1)}s.';
    } catch (e) {
      modelLoadStatus = 'Failed to load model: $e';
    } finally {
      isModelLoading = false;
      notifyListeners();
    }
  }

  bool get isUsingLightTierForHeavyStage => selectedModelSpec.tier == ModelTier.light;

  Future<void> runStage(StageDefinition def) async {
    if (!_llmEngine.isLoaded) {
      await _llmEngine.loadModel(spec: selectedModelSpec, localFilePath: 'preview');
    }

    stageResults[def.id] = StageResult(stageId: def.id, status: StageStatus.running);
    notifyListeners();

    try {
      final userData = idea.toPromptText();
      final result = await Guardrails.runValidatedStage(
        engine: _llmEngine,
        request: LlmRequest(
          stageId: def.id,
          systemPrompt: def.systemPrompt,
          userDataPrompt: userData,
        ),
        requiredKeys: def.requiredKeys,
        userInputText: userData,
        allowedReferences: idea.allowedReferences,
      );

      final warnings = List<String>.from(result.warnings);
      if (def.requiresNetworkInFullMode &&
          egressGate.mode == PrivacyMode.localOnly) {
        warnings.add(
          'Local only mode: external lookup skipped; only user-supplied references reviewed.',
        );
      }
      if (selectedModelSpec.tier == ModelTier.light &&
          !selectedModelSpec.recommendedStages.contains(def.id)) {
        warnings.add(
          'Light model tier active: verify "${def.title}" carefully or switch to Standard (Gemma 4 E2B).',
        );
      }

      stageResults[def.id] = StageResult(
        stageId: def.id,
        status: StageStatus.done,
        data: result.data,
        warnings: warnings,
        retried: result.retried,
        elapsedMs: result.metrics.elapsed.inMilliseconds,
        tokensPerSecond: result.metrics.tokensPerSecond,
        isFake: result.metrics.isFake,
      );
    } catch (e) {
      stageResults[def.id] = StageResult(
        stageId: def.id,
        status: StageStatus.failed,
        error: e.toString(),
      );
    }

    await _persistStageResults();
    notifyListeners();
  }

  Future<void> runAllStages() async {
    if (isRunningAll) return;
    isRunningAll = true;
    notifyListeners();
    try {
      for (final def in kPipelineStages) {
        await runStage(def);
      }
    } finally {
      isRunningAll = false;
      notifyListeners();
    }
  }

  Future<void> updateStageJson(String stageId, Map<String, dynamic> edited) async {
    final prev = stageResults[stageId];
    edited['disclaimer'] = kMandatoryDisclaimer;
    stageResults[stageId] = StageResult(
      stageId: stageId,
      status: StageStatus.done,
      data: edited,
      warnings: prev?.warnings ?? const [],
      retried: prev?.retried ?? false,
      elapsedMs: prev?.elapsedMs ?? 0,
      tokensPerSecond: prev?.tokensPerSecond ?? 0,
      isFake: prev?.isFake ?? false,
      editedByUser: true,
    );
    await _persistStageResults();
    notifyListeners();
  }

  Future<void> _persistStageResults() async {
    await store.setStageResults(
      stageResults.map((k, v) => MapEntry(k, v.toJson())),
    );
  }

  Future<void> markModuleCompleted(String moduleId) async {
    completedModules.add(moduleId);
    await store.setCompletedAcademyModules(completedModules.toList());
    notifyListeners();
  }

  List<String> extractKeywordsForPatentLinks() {
    final clarify = stageResults['clarify']?.data;
    if (clarify != null && clarify['concepts'] is List) {
      final list = <String>[];
      for (final item in clarify['concepts'] as List) {
        if (item is Map && item['concept'] != null) {
          list.add(item['concept'].toString());
        }
      }
      if (list.isNotEmpty) return list;
    }
    return idea.workingTitle
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 3)
        .take(5)
        .toList();
  }

  Future<void> deleteEverything() async {
    await _llmEngine.unload();
    egressGate.clearLog();
    egressGate.mode = PrivacyMode.localOnly;
    idea = IdeaInput();
    stageResults = {};
    completedModules = {};
    modelLoadStatus = 'All local data cleared.';
    await store.deleteEverything();
    notifyListeners();
  }
}
