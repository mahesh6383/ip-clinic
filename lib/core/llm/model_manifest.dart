/// Two-tier on-device model plan for IP Clinic.
enum ModelTier {
  light(
    label: 'Light',
    summary: 'Compact model for 4–6 GB RAM phones: extraction, summaries, and rewording.',
    recommendedMinRamGb: 4,
  ),
  standard(
    label: 'Standard',
    summary: 'Recommended on 8 GB+ RAM devices: full 8-stage IP analysis & manuscript draft.',
    recommendedMinRamGb: 8,
  );

  const ModelTier({
    required this.label,
    required this.summary,
    required this.recommendedMinRamGb,
  });

  final String label;
  final String summary;
  final int recommendedMinRamGb;
}

class ModelSpec {
  const ModelSpec({
    required this.id,
    required this.name,
    required this.tier,
    required this.fileName,
    required this.approxSizeBytes,
    required this.sha256,
    required this.recommendedMinRamGb,
    required this.recommendedStages,
    required this.limitationsNote,
    required this.downloadUrl,
    this.requiresHfToken = false,
    this.licenseUrl,
    this.licenceName = '',
  });

  final String id;
  final String name;
  final ModelTier tier;
  final String fileName;
  final int approxSizeBytes;
  /// Empty string means skip hard SHA-256 mismatch fail until pinned from official card.
  final String sha256;
  final int recommendedMinRamGb;
  final List<String> recommendedStages;
  final String limitationsNote;
  final String downloadUrl;
  final bool requiresHfToken;
  final String? licenseUrl;
  final String licenceName;

  String get formattedSize {
    final gb = approxSizeBytes / (1024 * 1024 * 1024);
    if (gb >= 1.0) {
      return '${gb.toStringAsFixed(2)} GB';
    }
    final mb = approxSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(0)} MB';
  }
}

/// Bundled catalog defaults. All downloads are routed through EgressGate and
/// saved inside the app-private sandbox directory.
class ModelCatalog {
  static const ModelSpec gemma4E2b = ModelSpec(
    id: 'gemma-4-e2b-it',
    name: 'Gemma 4 E2B',
    tier: ModelTier.standard,
    fileName: 'gemma-4-E2B-it.litertlm',
    approxSizeBytes: 2588147712,
    sha256: '181938105e0eefd105961417e8da75903eacda102c4fce9ce90f50b97139a63c',
    recommendedMinRamGb: 8,
    recommendedStages: [
      'clarify',
      'literature',
      'priorart',
      'market',
      'significance',
      'risks',
      'review',
      'polish',
    ],
    limitationsNote:
        'Best on-device quality for all 8 stages & manuscript drafts on 8 GB+ RAM phones.',
    downloadUrl:
        'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/main/gemma-4-E2B-it.litertlm',
    requiresHfToken: true,
    licenseUrl: 'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm',
    licenceName: 'Gemma Terms (requires free HF read token)',
  );

  static const ModelSpec qwen306bInt4Light = ModelSpec(
    id: 'qwen3-0.6b-int4-light',
    name: 'Qwen3 0.6B INT4 (Light)',
    tier: ModelTier.light,
    fileName: 'Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm',
    approxSizeBytes: 343932928, // ~328 MiB
    // TODO: Pin exact SHA-256 after first verified download.
    sha256: '',
    recommendedMinRamGb: 4,
    recommendedStages: ['clarify', 'polish'],
    limitationsNote:
        'Smallest one-tap ungated download (~328 MiB, no account needed). Fast summaries, extraction & drafting; verify Section 3 risks carefully.',
    downloadUrl:
        'https://huggingface.co/litert-community/Qwen3-0.6B/resolve/main/Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm',
    requiresHfToken: false,
    licenseUrl: 'https://huggingface.co/litert-community/Qwen3-0.6B',
    licenceName: 'Apache 2.0 (ungated)',
  );

  static const ModelSpec qwen306bLight = ModelSpec(
    id: 'qwen3-0.6b-light',
    name: 'Qwen3 0.6B (Light fallback)',
    tier: ModelTier.light,
    fileName: 'Qwen3-0.6B.litertlm',
    approxSizeBytes: 643825664, // ~614 MB
    sha256: '',
    recommendedMinRamGb: 4,
    recommendedStages: ['clarify', 'polish'],
    limitationsNote:
        'One-tap ungated fallback (no account needed). Use if the INT4 build shows issues on your device; verify Section 3 risks carefully.',
    downloadUrl:
        'https://huggingface.co/litert-community/Qwen3-0.6B/resolve/main/Qwen3-0.6B.litertlm',
    requiresHfToken: false,
    licenseUrl: 'https://huggingface.co/litert-community/Qwen3-0.6B',
    licenceName: 'Apache 2.0 (ungated)',
  );

  static const ModelSpec gemma31bLight = ModelSpec(
    id: 'gemma-3-1b-compressed',
    name: 'Gemma 3 1B (Light)',
    tier: ModelTier.light,
    fileName: 'gemma3-1b-it-int4.litertlm',
    approxSizeBytes: 584056832, // ~557 MB
    sha256: '',
    recommendedMinRamGb: 4,
    recommendedStages: ['clarify', 'polish'],
    limitationsNote:
        'Compact Gemma option for 4–6 GB RAM phones. Best for field extraction and short summaries.',
    downloadUrl:
        'https://huggingface.co/litert-community/Gemma3-1B-IT/resolve/main/gemma3-1b-it-int4.litertlm',
    requiresHfToken: true,
    licenseUrl: 'https://huggingface.co/litert-community/Gemma3-1B-IT',
    licenceName: 'Gemma Terms (requires free HF read token)',
  );

  static const List<ModelSpec> all = [
    qwen306bInt4Light,
    qwen306bLight,
    gemma4E2b,
    gemma31bLight,
  ];

  static ModelSpec recommendFor({required int deviceRamGb, required int freeStorageMb}) {
    if (deviceRamGb >= 8 && freeStorageMb >= 3500) {
      return gemma4E2b;
    }
    return qwen306bInt4Light;
  }
}
