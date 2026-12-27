import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/egress/egress_gate.dart';
import '../core/guardrails/guardrails.dart';
import '../core/llm/fake_llm_engine.dart';
import '../core/llm/litert_lm_engine.dart';
import '../core/llm/llm_engine.dart';
import '../core/llm/model_downloader.dart';
import '../core/llm/model_manifest.dart';
import '../core/research/research_client.dart';
import '../core/storage/app_store.dart';
import '../features/intake/idea_models.dart';
import '../features/pipeline/stage_definitions.dart';
import '../features/report/manuscript_formatter.dart';
import '../features/report/pdf_exporter.dart';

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
    ModelDownloader? modelDownloader,
    ResearchClient? researchClient,
  })  : _llmEngine = llmEngine ?? FakeLlmEngine(),
        modelDownloader = modelDownloader ?? ModelDownloader(egressGate: egressGate),
        researchClient = researchClient ?? ResearchClient(egressGate: egressGate);

  final AppStore store;
  final EgressGate egressGate;
  final ModelDownloader modelDownloader;
  final ResearchClient researchClient;
  LlmEngine _llmEngine;

  LlmEngine get llmEngine => _llmEngine;
  ModelSpec selectedModelSpec = ModelCatalog.qwen306bLight;
  LlmBackend selectedBackend = LlmBackend.auto;
  String modelLoadStatus = 'Preview mode active — tap "Set up local model" to run on-device AI.';
  bool isModelLoading = false;
  bool isRealModelInstalled = false;
  bool isRealModelLoaded = false;

  // One-tap download state
  bool isDownloadingModel = false;
  bool _cancelDownloadFlag = false;
  ModelDownloadProgress? downloadProgress;
  String? downloadError;

  // Research state (OpenAlex + Crossref)
  List<PaperRecord> retrievedPapers = [];
  bool isSearchingPapers = false;
  String? researchStatus;

  IdeaInput idea = IdeaInput();
  Map<String, String> kindLabels = {};
  Map<String, List<FollowUpQuestion>> questionsByKind = {};
  Map<String, StageResult> stageResults = {};
  List<AcademyModule> academyModules = [];
  List<GlossaryEntry> glossary = [];
  Set<String> completedModules = {};

  bool isRunningAll = false;
  int _sampleIdeaIndex = 0;

  bool get onboardingDone => store.onboardingDone;

  Future<void> completeOnboarding() async {
    await store.setOnboardingDone(true);
    notifyListeners();
  }

  Future<void> initialize({bool checkDiskModel = true}) async {
    egressGate.mode = store.privacyMode;
    final storedIdea = store.activeIdea;
    if (storedIdea != null) {
      idea = IdeaInput.fromJson(storedIdea);
    }
    final storedResults = store.stageResults;
    stageResults = storedResults.map(
      (k, v) => MapEntry(k, StageResult.fromJson(Map<String, dynamic>.from(v as Map))),
    );
    retrievedPapers = store.retrievedPapers.map(PaperRecord.fromJson).toList();
    completedModules = store.completedAcademyModules.toSet();

    await _loadBundledConfigs();
    if (checkDiskModel) {
      await _checkInstalledModelOnDisk();
    }
    notifyListeners();
  }

  Future<void> _checkInstalledModelOnDisk() async {
    try {
      for (final spec in ModelCatalog.all) {
        if (await modelDownloader.isInstalled(spec)) {
          selectedModelSpec = spec;
          isRealModelInstalled = true;
          modelLoadStatus = '${spec.name} is installed in the app sandbox. Tap Load to start.';
          return;
        }
      }
      final savedPath = store.savedModelPath;
      if (savedPath != null && savedPath.isNotEmpty) {
        modelLoadStatus = 'Saved model path ready: $savedPath';
      }
    } catch (_) {
      // Ignore path_provider unavailable in pure unit tests.
    }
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
    } catch (_) {}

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
    } catch (_) {}
  }

  /// Dynamic follow-up questions surfaced *during* the pipeline based on
  /// the idea kind and what Stage 1 (`clarify`) flagged as unclear.
  List<FollowUpQuestion> get adaptiveFollowUpQuestions {
    final questions = <FollowUpQuestion>[];
    final seenIds = <String>{};

    final clarify = stageResults['clarify']?.data;
    if (clarify != null && clarify['unclear_points'] is List) {
      var idx = 1;
      for (final raw in clarify['unclear_points'] as List) {
        final text = raw.toString().trim();
        if (text.isEmpty) continue;
        final id = 'clarify_gap_$idx';
        questions.add(FollowUpQuestion(id: id, prompt: text));
        seenIds.add(id);
        idx += 1;
        if (idx > 3) break;
      }
    }

    final kindQs = questionsByKind[idea.kind] ?? const [];
    for (final q in kindQs.take(3)) {
      if (seenIds.add(q.id)) {
        questions.add(q);
      }
    }
    return questions;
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

  Future<void> updateFollowUpAnswer(String id, String value) async {
    idea.followUpAnswers[id] = value.trim();
    await store.setActiveIdea(idea.toJson());
    notifyListeners();
  }

  Future<void> loadNextSampleIdea() async {
    final samples = buildSampleIdeas();
    final sample = samples[_sampleIdeaIndex % samples.length];
    _sampleIdeaIndex += 1;
    await saveIdea(sample);
  }

  void pauseModelDownload() {
    _cancelDownloadFlag = true;
  }

  /// One-tap download, SHA-256 verification, and auto-load into LiteRT-LM.
  Future<void> downloadAndSetupModel({
    required ModelSpec spec,
    required bool userConfirmed,
    String? optionalHfToken,
  }) async {
    selectedModelSpec = spec;
    isDownloadingModel = true;
    _cancelDownloadFlag = false;
    downloadError = null;
    downloadProgress = ModelDownloadProgress(
      receivedBytes: 0,
      totalBytes: spec.approxSizeBytes,
      stageLabel: 'Starting download...',
    );
    notifyListeners();

    try {
      final path = await modelDownloader.downloadAndVerify(
        spec: spec,
        userConfirmed: userConfirmed,
        optionalHfToken: optionalHfToken,
        isCancelled: () => _cancelDownloadFlag,
        onProgress: (p) {
          downloadProgress = p;
          notifyListeners();
        },
      );
      isRealModelInstalled = true;
      isDownloadingModel = false;
      await loadLocalLiteRtModel(path);
    } catch (e) {
      downloadError = e.toString();
      isDownloadingModel = false;
      notifyListeners();
    }
  }

  Future<void> usePreviewEngine() async {
    await _llmEngine.unload();
    _llmEngine = FakeLlmEngine();
    isRealModelLoaded = false;
    await _llmEngine.loadModel(spec: selectedModelSpec, localFilePath: 'preview');
    modelLoadStatus = 'Preview mode active (simulated) — no weights loaded.';
    notifyListeners();
  }

  Future<void> loadLocalLiteRtModel(String filePath) async {
    isModelLoading = true;
    modelLoadStatus = 'Loading ${selectedModelSpec.name} inside sandbox...';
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
      isRealModelLoaded = true;
      isRealModelInstalled = true;
      await store.setSavedModelPath(filePath.trim());
      final secs = (realEngine.lastLoadDuration?.inMilliseconds ?? 0) / 1000.0;
      modelLoadStatus =
          'Ready: ${selectedModelSpec.name} (${selectedBackend.name}) loaded in ${secs.toStringAsFixed(1)}s.';
    } catch (e) {
      isRealModelLoaded = false;
      modelLoadStatus = 'Failed to load model: $e';
    } finally {
      isModelLoading = false;
      notifyListeners();
    }
  }

  Future<void> runLiteratureSearch({required String keywords, required bool userConfirmed}) async {
    isSearchingPapers = true;
    researchStatus = 'Searching OpenAlex with keywords only...';
    notifyListeners();
    try {
      final results = await researchClient.searchOpenAlex(
        keywords: keywords,
        userConfirmed: userConfirmed,
      );
      retrievedPapers = results;
      await store.setRetrievedPapers(results.map((p) => p.toJson()).toList());
      researchStatus = results.isEmpty
          ? 'No matching papers found for "$keywords". Try broader terms.'
          : 'Retrieved ${results.length} real paper(s) from OpenAlex.';
    } catch (e) {
      researchStatus = 'Search blocked or failed: $e';
    } finally {
      isSearchingPapers = false;
      notifyListeners();
    }
  }

  Future<void> verifyRetrievedDoisWithCrossref({required bool userConfirmed}) async {
    isSearchingPapers = true;
    researchStatus = 'Verifying DOIs via Crossref...';
    notifyListeners();
    try {
      var verified = 0;
      final updated = <PaperRecord>[];
      for (final p in retrievedPapers) {
        if (p.doi.isEmpty) {
          updated.add(p);
          continue;
        }
        final ok = await researchClient.verifyDoiWithCrossref(
          doi: p.doi,
          userConfirmed: userConfirmed,
        );
        if (ok) verified += 1;
        updated.add(p.copyWith(verifiedByCrossref: ok));
      }
      retrievedPapers = updated;
      await store.setRetrievedPapers(updated.map((p) => p.toJson()).toList());
      researchStatus = 'Crossref check complete: $verified verified.';
    } catch (e) {
      researchStatus = 'Crossref check blocked or failed: $e';
    } finally {
      isSearchingPapers = false;
      notifyListeners();
    }
  }

  List<String> get _allowedReferences => [
        ...idea.allowedReferences,
        ...retrievedPapers.map((p) => p.doi).where((d) => d.isNotEmpty),
        ...retrievedPapers.map((p) => p.title).where((t) => t.length >= 6),
      ];

  Future<void> runStage(StageDefinition def) async {
    if (!_llmEngine.isLoaded) {
      await _llmEngine.loadModel(spec: selectedModelSpec, localFilePath: 'preview');
    }

    stageResults[def.id] = StageResult(stageId: def.id, status: StageStatus.running);
    notifyListeners();

    try {
      final userData = StringBuffer(idea.toPromptText());
      if (def.id == 'literature' && retrievedPapers.isNotEmpty) {
        userData.writeln('\nRetrieved verified papers (OpenAlex):');
        for (final p in retrievedPapers) {
          userData.writeln('- ${p.toCitationLine()}');
        }
      }
      final inputText = userData.toString();

      final result = await Guardrails.runValidatedStage(
        engine: _llmEngine,
        request: LlmRequest(
          stageId: def.id,
          systemPrompt: def.systemPrompt,
          userDataPrompt: inputText,
        ),
        requiredKeys: def.requiredKeys,
        userInputText: inputText,
        allowedReferences: _allowedReferences,
      );

      final warnings = List<String>.from(result.warnings);
      if (def.id == 'literature' && retrievedPapers.isNotEmpty) {
        // Always display actual retrieved records verbatim.
        result.data['closest_papers'] = retrievedPapers
            .take(3)
            .map((p) => p.toCitationLine())
            .toList();
      }
      if (def.requiresNetworkInFullMode &&
          egressGate.mode == PrivacyMode.localOnly &&
          retrievedPapers.isEmpty) {
        warnings.add(
          'Local only mode: external OpenAlex/Crossref check skipped. Switch to Search mode to fetch verified papers using keywords only.',
        );
      }
      if (selectedModelSpec.tier == ModelTier.light &&
          !selectedModelSpec.recommendedStages.contains(def.id)) {
        warnings.add(
          'Light model active: review "${def.title}" carefully or switch to Standard (Gemma 4 E2B).',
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

  Future<String> exportPdf() async {
    final manuscript = ManuscriptFormatter.buildDraft(
      idea: idea,
      stageResults: stageResults,
      retrievedPapers: retrievedPapers,
    );
    return PdfExporter.saveReportPdf(
      idea: idea,
      stageResults: stageResults,
      retrievedPapers: retrievedPapers,
      patentKeywords: extractKeywordsForPatentLinks(),
      manuscriptMarkdown: manuscript,
    );
  }

  Future<void> deleteEverything() async {
    await _llmEngine.unload();
    try {
      await modelDownloader.deleteAllModels();
    } catch (_) {}
    egressGate.clearLog();
    egressGate.mode = PrivacyMode.localOnly;
    idea = IdeaInput();
    stageResults = {};
    retrievedPapers = [];
    completedModules = {};
    isRealModelInstalled = false;
    isRealModelLoaded = false;
    modelLoadStatus = 'All local data and downloaded models cleared.';
    await store.deleteEverything();
    notifyListeners();
  }
}
