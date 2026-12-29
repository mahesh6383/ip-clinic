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
  static const ModelSpec qwen306bFull = ModelSpec(
    id: 'qwen3-0.6b-full',
    name: 'Qwen3 0.6B (Full, about 614 MB)',
    tier: ModelTier.light,
    fileName: 'Qwen3-0.6B.litertlm',
    approxSizeBytes: 643825664, // ~614 MB
    sha256: '',
    recommendedMinRamGb: 4,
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
    limitationsNote: 'Stock Qwen3 0.6B model for the full eight-stage flow. It is larger than the INT4 build; speed and output quality still need phone testing.',
    downloadUrl: 'https://huggingface.co/litert-community/Qwen3-0.6B/resolve/main/Qwen3-0.6B.litertlm',
    requiresHfToken: false,
    licenseUrl: 'https://huggingface.co/litert-community/Qwen3-0.6B',
    licenceName: 'Apache 2.0 (ungated)',
  );

  static const List<ModelSpec> all = [qwen306bFull];

  static ModelSpec recommendFor({
    required int deviceRamGb,
    required int freeStorageMb,
  }) {
    return qwen306bFull;
  }
}
