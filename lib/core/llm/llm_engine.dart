import 'model_manifest.dart';

enum LlmBackend { auto, gpu, cpu }

class LlmMetrics {
  const LlmMetrics({
    required this.elapsed,
    this.timeToFirstToken,
    this.outputChars = 0,
    this.estimatedTokens = 0,
    this.tokensPerSecond = 0,
    this.backendUsed = 'unknown',
    this.isFake = false,
    this.cpuTimeMs,
    this.pssBeforeKb,
    this.pssAfterKb,
  });

  final Duration elapsed;
  final Duration? timeToFirstToken;
  final int outputChars;
  final int estimatedTokens;
  final double tokensPerSecond;
  final String backendUsed;
  final bool isFake;
  final int? cpuTimeMs;
  final int? pssBeforeKb;
  final int? pssAfterKb;
}

class LlmRequest {
  const LlmRequest({
    required this.stageId,
    required this.systemPrompt,
    required this.userDataPrompt,
    this.maxOutputTokens = 384,
    this.temperature = 0.2,
  });

  final String stageId;
  final String systemPrompt;

  /// Untrusted user/document data must always be kept separate as data.
  final String userDataPrompt;

  /// Hard generation cap for this stage's reply, excluding the prompt.
  final int maxOutputTokens;
  final double temperature;
}

class LlmResponse {
  const LlmResponse({required this.rawText, required this.metrics});

  final String rawText;
  final LlmMetrics metrics;
}

/// Abstract on-device inference seam.
///
/// The model has no network, file system, or shell access.
abstract interface class LlmEngine {
  String get engineName;
  bool get isLoaded;
  ModelSpec? get activeModel;
  Duration? get lastLoadDuration;

  Future<void> loadModel({
    required ModelSpec spec,
    required String localFilePath,
    LlmBackend backend = LlmBackend.auto,
  });

  Future<LlmResponse> generate(
    LlmRequest request, {
    void Function(String chunk)? onChunk,
  });

  Future<void> unload();
}
