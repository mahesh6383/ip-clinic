/// Two-tier on-device model plan for IP Clinic.
enum ModelTier {
  light(
    label: 'Light',
    summary: 'Field extraction, short summaries, and rewording on low-RAM phones.',
    recommendedMinRamGb: 4,
  ),
  standard(
    label: 'Standard',
    summary: 'Most local analysis stages on 8 GB+ phones, MacBooks, and Windows laptops.',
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
    this.downloadUrl,
  });

  final String id;
  final String name;
  final ModelTier tier;
  final String fileName;
  final int approxSizeBytes;
  /// Empty string means checksum must be verified/pinned before enabling remote download.
  final String sha256;
  final int recommendedMinRamGb;
  final List<String> recommendedStages;
  final String limitationsNote;
  final String? downloadUrl;

  String get formattedSize {
    final gb = approxSizeBytes / (1024 * 1024 * 1024);
    if (gb >= 1.0) {
      return '${gb.toStringAsFixed(2)} GB';
    }
    final mb = approxSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(0)} MB';
  }
}

/// Bundled catalog defaults. Can later be refreshed via signed public config.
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
        'Default for 8 GB+ RAM devices. Always verify outputs; research support only.',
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
        'Best for field extraction, short summaries, and rewording. Deeper Section 3 and risk analysis may be incomplete.',
  );

  static const ModelSpec qwen306bLight = ModelSpec(
    id: 'qwen3-0.6b-light',
    name: 'Qwen3 0.6B (Light)',
    tier: ModelTier.light,
    fileName: 'qwen3-0.6b.litertlm',
    approxSizeBytes: 643825664, // ~614 MB
    sha256: '',
    recommendedMinRamGb: 4,
    recommendedStages: ['clarify', 'polish'],
    limitationsNote:
        'Compact fallback for low-RAM phones. Best for extraction, summaries, and rewording.',
  );

  static const List<ModelSpec> all = [
    gemma4E2b,
    gemma31bLight,
    qwen306bLight,
  ];

  static ModelSpec recommendFor({required int deviceRamGb, required int freeStorageMb}) {
    if (deviceRamGb >= 8 && freeStorageMb >= 3500) {
      return gemma4E2b;
    }
    return gemma31bLight;
  }
}
