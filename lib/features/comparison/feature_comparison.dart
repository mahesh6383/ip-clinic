import '../../core/research/research_client.dart';

enum ComparisonScope { title, abstract, fullText }

extension ComparisonScopeLabel on ComparisonScope {
  String get label => switch (this) {
    ComparisonScope.title => 'Title',
    ComparisonScope.abstract => 'Abstract',
    ComparisonScope.fullText => 'Full text',
  };
}

enum ComparisonCellStatus { found, partly, notFoundInText, notChecked }

extension ComparisonCellStatusLabel on ComparisonCellStatus {
  String get label => switch (this) {
    ComparisonCellStatus.found => 'Found',
    ComparisonCellStatus.partly => 'Partly',
    ComparisonCellStatus.notFoundInText => 'Not found in text checked',
    ComparisonCellStatus.notChecked => 'Not checked',
  };
}

class ComparisonFeature {
  const ComparisonFeature({
    required this.id,
    required this.text,
    required this.confirmed,
    this.modelSuggested = false,
  });

  final String id;
  final String text;
  final bool confirmed;
  final bool modelSuggested;

  ComparisonFeature copyWith({String? text, bool? confirmed}) =>
      ComparisonFeature(
        id: id,
        text: text ?? this.text,
        confirmed: confirmed ?? this.confirmed,
        modelSuggested: modelSuggested,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'confirmed': confirmed,
    'modelSuggested': modelSuggested,
  };

  factory ComparisonFeature.fromJson(Map<String, dynamic> json) =>
      ComparisonFeature(
        id: json['id'] as String? ?? '',
        text: json['text'] as String? ?? '',
        confirmed: json['confirmed'] as bool? ?? false,
        modelSuggested: json['modelSuggested'] as bool? ?? false,
      );
}

class ComparisonSource {
  const ComparisonSource({
    required this.id,
    required this.kind,
    required this.title,
    required this.number,
    required this.link,
    required this.citation,
    required this.text,
    required this.scope,
  });

  final String id;
  final String kind; // paper | patent
  final String title;
  final String number;
  final String link;
  final String citation;
  final String text;
  final ComparisonScope scope;

  factory ComparisonSource.fromPaper(PaperRecord paper) {
    final useAbstract = paper.abstractText.trim().isNotEmpty;
    final id = paper.doi.trim().isNotEmpty
        ? 'paper:${paper.doi.trim().toLowerCase()}'
        : 'paper:${paper.title.toLowerCase().trim()}';
    return ComparisonSource(
      id: id,
      kind: 'paper',
      title: paper.title,
      number: '',
      link: paper.url,
      citation: paper.toCitationLine(),
      text: useAbstract ? paper.abstractText : paper.title,
      scope: useAbstract ? ComparisonScope.abstract : ComparisonScope.title,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'title': title,
    'number': number,
    'link': link,
    'citation': citation,
    'text': text,
    'scope': scope.name,
  };

  factory ComparisonSource.fromJson(Map<String, dynamic> json) =>
      ComparisonSource(
        id: json['id'] as String? ?? '',
        kind: json['kind'] as String? ?? 'paper',
        title: json['title'] as String? ?? '',
        number: json['number'] as String? ?? '',
        link: json['link'] as String? ?? '',
        citation: json['citation'] as String? ?? '',
        text: json['text'] as String? ?? '',
        scope: ComparisonScope.values.firstWhere(
          (scope) => scope.name == json['scope'],
          orElse: () => ComparisonScope.title,
        ),
      );
}

class ComparisonCell {
  const ComparisonCell({
    required this.featureId,
    required this.sourceId,
    this.status = ComparisonCellStatus.notChecked,
    this.confirmedPassage = '',
  });

  final String featureId;
  final String sourceId;
  final ComparisonCellStatus status;
  final String confirmedPassage;

  ComparisonCell copyWith({
    ComparisonCellStatus? status,
    String? confirmedPassage,
  }) => ComparisonCell(
    featureId: featureId,
    sourceId: sourceId,
    status: status ?? this.status,
    confirmedPassage: confirmedPassage ?? this.confirmedPassage,
  );

  Map<String, dynamic> toJson() => {
    'featureId': featureId,
    'sourceId': sourceId,
    'status': status.name,
    'confirmedPassage': confirmedPassage,
  };

  factory ComparisonCell.fromJson(Map<String, dynamic> json) => ComparisonCell(
    featureId: json['featureId'] as String? ?? '',
    sourceId: json['sourceId'] as String? ?? '',
    status: ComparisonCellStatus.values.firstWhere(
      (status) => status.name == json['status'],
      orElse: () => ComparisonCellStatus.notChecked,
    ),
    confirmedPassage: json['confirmedPassage'] as String? ?? '',
  );
}

class FeatureComparison {
  const FeatureComparison({
    this.features = const [],
    this.sources = const [],
    this.cells = const [],
  });

  final List<ComparisonFeature> features;
  final List<ComparisonSource> sources;
  final List<ComparisonCell> cells;

  bool get canCompare =>
      features.length >= 4 &&
      features.length <= 8 &&
      features.every(
        (feature) => feature.confirmed && feature.text.trim().isNotEmpty,
      ) &&
      sources.isNotEmpty;

  List<
    ({
      String feature,
      String source,
      String scope,
      String status,
      String passage,
    })
  >
  get exportRows => [
    for (final feature in features.where(
      (item) => item.confirmed && item.text.trim().isNotEmpty,
    ))
      for (final source in sources)
        (
          feature: feature.text,
          source: source.kind == 'patent'
              ? '${source.number} — ${source.title}'
              : source.citation,
          scope: source.scope.label,
          status: cellFor(feature.id, source.id).status.label,
          passage: cellFor(feature.id, source.id).confirmedPassage,
        ),
  ];

  ComparisonCell cellFor(String featureId, String sourceId) => cells.firstWhere(
    (cell) => cell.featureId == featureId && cell.sourceId == sourceId,
    orElse: () => ComparisonCell(featureId: featureId, sourceId: sourceId),
  );

  FeatureComparison copyWith({
    List<ComparisonFeature>? features,
    List<ComparisonSource>? sources,
    List<ComparisonCell>? cells,
  }) => FeatureComparison(
    features: features ?? this.features,
    sources: sources ?? this.sources,
    cells: cells ?? this.cells,
  );

  FeatureComparison updateCell({
    required String featureId,
    required String sourceId,
    required ComparisonCellStatus status,
    String confirmedPassage = '',
  }) {
    ComparisonSource? source;
    ComparisonFeature? feature;
    for (final item in sources) {
      if (item.id == sourceId) source = item;
    }
    for (final item in features) {
      if (item.id == featureId) feature = item;
    }
    if (source == null || feature == null) {
      throw ArgumentError(
        'Comparison cell must refer to a saved feature and source.',
      );
    }
    if ((status == ComparisonCellStatus.found ||
            status == ComparisonCellStatus.partly) &&
        (confirmedPassage.isEmpty || !source.text.contains(confirmedPassage))) {
      throw ArgumentError(
        'A confirmed passage must appear in the checked source text.',
      );
    }
    final updated = ComparisonCell(
      featureId: featureId,
      sourceId: sourceId,
      status: status,
      confirmedPassage: confirmedPassage,
    );
    return copyWith(
      cells: [
        for (final old in cells)
          if (old.featureId != featureId || old.sourceId != sourceId) old,
        updated,
      ],
    );
  }

  FeatureComparison mergePaperSources(List<PaperRecord> papers) {
    final knownIds = sources.map((source) => source.id).toSet();
    final additions = papers
        .map(ComparisonSource.fromPaper)
        .where((source) => !knownIds.contains(source.id));
    return copyWith(sources: [...sources, ...additions]);
  }

  Map<String, dynamic> toJson() => {
    'features': features.map((feature) => feature.toJson()).toList(),
    'sources': sources.map((source) => source.toJson()).toList(),
    'cells': cells.map((cell) => cell.toJson()).toList(),
  };

  factory FeatureComparison.fromJson(Map<String, dynamic> json) =>
      FeatureComparison(
        features: (json['features'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (m) => ComparisonFeature.fromJson(Map<String, dynamic>.from(m)),
            )
            .toList(),
        sources: (json['sources'] as List? ?? const [])
            .whereType<Map>()
            .map((m) => ComparisonSource.fromJson(Map<String, dynamic>.from(m)))
            .toList(),
        cells: (json['cells'] as List? ?? const [])
            .whereType<Map>()
            .map((m) => ComparisonCell.fromJson(Map<String, dynamic>.from(m)))
            .toList(),
      );
}

class CandidatePassage {
  const CandidatePassage({required this.text, required this.matchedTerms});

  final String text;
  final List<String> matchedTerms;
}

class KeywordPassageMatcher {
  static const _ignored = {
    'and',
    'are',
    'for',
    'from',
    'into',
    'its',
    'that',
    'the',
    'this',
    'with',
    'using',
    'use',
    'used',
    'which',
    'when',
    'where',
    'what',
    'such',
    'than',
    'have',
    'has',
    'will',
    'can',
    'may',
    'new',
    'based',
    'system',
    'method',
  };

  static List<CandidatePassage> find(String feature, String sourceText) {
    final terms = _tokens(feature)
        .where((term) => !_ignored.contains(term))
        .toSet();
    if (terms.isEmpty || sourceText.trim().isEmpty) return const [];
    final passages = sourceText
        .split(RegExp(r'(?<=[.!?])\s+|\n+'))
        .map((passage) => passage.trim())
        .where((passage) => passage.isNotEmpty);
    final ranked = <CandidatePassage>[];
    for (final passage in passages) {
      final bodyTerms = _tokens(passage).toSet();
      final matches = terms.where(bodyTerms.contains).toList();
      if (matches.isNotEmpty) {
        ranked.add(CandidatePassage(text: passage, matchedTerms: matches));
      }
    }
    ranked.sort(
      (a, b) => b.matchedTerms.length.compareTo(a.matchedTerms.length),
    );
    return ranked.take(3).toList();
  }

  static List<String> _tokens(String value) =>
      RegExp(r'[a-z0-9]{3,}')
          .allMatches(value.toLowerCase())
          .map((match) => match.group(0)!)
          .toList();
}
