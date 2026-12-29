import 'dart:convert';

import '../egress/egress_gate.dart';

class PaperRecord {
  const PaperRecord({
    required this.title,
    required this.year,
    required this.authors,
    required this.venue,
    required this.doi,
    required this.url,
    this.sourceName = 'OpenAlex',
    this.abstractText = '',
    this.verifiedByCrossref = false,
  });

  final String title;
  final int? year;
  final List<String> authors;
  final String venue;
  final String doi;
  final String url;
  final String sourceName;
  final String abstractText;
  final bool verifiedByCrossref;

  String toCitationLine() {
    final authorStr = authors.isEmpty
        ? 'Unknown authors'
        : authors.take(3).join(', ');
    final yr = year != null ? ' ($year)' : '';
    final doiPart = doi.isNotEmpty ? ' — DOI: $doi' : '';
    final sourcePart = sourceName.isNotEmpty ? ' — Source: $sourceName' : '';
    return '$title — $authorStr$yr$sourcePart$doiPart';
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'year': year,
    'authors': authors,
    'venue': venue,
    'doi': doi,
    'url': url,
    'sourceName': sourceName,
    'abstractText': abstractText,
    'verifiedByCrossref': verifiedByCrossref,
  };

  factory PaperRecord.fromJson(Map<String, dynamic> json) => PaperRecord(
    title: json['title'] as String? ?? '',
    year: json['year'] as int?,
    authors: List<String>.from(json['authors'] as List? ?? const []),
    venue: json['venue'] as String? ?? '',
    doi: json['doi'] as String? ?? '',
    url: json['url'] as String? ?? '',
    sourceName: json['sourceName'] as String? ?? 'OpenAlex',
    abstractText: json['abstractText'] as String? ?? '',
    verifiedByCrossref: json['verifiedByCrossref'] as bool? ?? false,
  );

  PaperRecord copyWith({bool? verifiedByCrossref}) => PaperRecord(
    title: title,
    year: year,
    authors: authors,
    venue: venue,
    doi: doi,
    url: url,
    sourceName: sourceName,
    abstractText: abstractText,
    verifiedByCrossref: verifiedByCrossref ?? this.verifiedByCrossref,
  );
}

/// Public literature search & DOI verification routed strictly through [EgressGate].
///
/// Only short user-reviewed keywords and DOIs leave the device.
class ResearchClient {
  ResearchClient({required this.egressGate});
  final EgressGate egressGate;

  Future<List<PaperRecord>> searchOpenAlex({
    required String keywords,
    required bool userConfirmed,
    int limit = 5,
  }) async {
    final q = keywords.trim();
    if (q.isEmpty) return const [];

    final uri = Uri.https('api.openalex.org', '/works', {
      'search': q,
      'per-page': '$limit',
      'select': 'title,publication_year,doi,authorships,primary_location,abstract_inverted_index',
    });

    final response = await egressGate.send(
      EgressRequest(
        method: 'GET',
        uri: uri,
        purpose: EgressPurpose.keywordSearch,
        headers: const {
          'User-Agent': 'IPClinic/1.0 (campus research assistant)',
        },
        payloadPreview: q,
        userConfirmed: userConfirmed,
      ),
    );

    if (response.statusCode != 200) {
      throw StateError('OpenAlex returned HTTP ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final results = decoded['results'] as List? ?? const [];
    final papers = <PaperRecord>[];
    for (final raw in results.whereType<Map>()) {
      final title = (raw['title'] ?? '').toString().trim();
      if (title.isEmpty) continue;
      final rawDoi = (raw['doi'] ?? '').toString().trim();
      final doi = rawDoi.replaceFirst(
        RegExp(r'^https?://doi\.org/', caseSensitive: false),
        '',
      );
      final authors = (raw['authorships'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (a) => ((a['author'] as Map?)?['display_name'] ?? '')
                .toString()
                .trim(),
          )
          .where((n) => n.isNotEmpty)
          .take(4)
          .toList();
      final venue =
          (((raw['primary_location'] as Map?)?['source']
                      as Map?)?['display_name'] ??
                  '')
              .toString()
              .trim();
      final abstractText = _reconstructAbstract(raw['abstract_inverted_index']);
      papers.add(
        PaperRecord(
          title: title,
          year: raw['publication_year'] as int?,
          authors: authors,
          venue: venue,
          doi: doi,
          url: rawDoi.isNotEmpty ? rawDoi : '',
          sourceName: 'OpenAlex',
          abstractText: abstractText,
        ),
      );
    }
    return papers;
  }

  /// Searches Crossref's deposited scholarly metadata using the same
  /// user-reviewed short keyword string sent to OpenAlex.
  Future<List<PaperRecord>> searchCrossref({
    required String keywords,
    required bool userConfirmed,
    int limit = 5,
  }) async {
    final q = keywords.trim();
    if (q.isEmpty) return const [];

    final uri = Uri.https('api.crossref.org', '/works', {
      'query.bibliographic': q,
      'rows': '$limit',
      'select': 'DOI,title,author,published,container-title,URL',
    });
    final response = await egressGate.send(
      EgressRequest(
        method: 'GET',
        uri: uri,
        purpose: EgressPurpose.keywordSearch,
        headers: const {
          'User-Agent': 'IPClinic/1.0 (campus research assistant)',
        },
        payloadPreview: q,
        userConfirmed: userConfirmed,
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Crossref search returned HTTP ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final message = decoded['message'] as Map? ?? const {};
    final items = message['items'] as List? ?? const [];
    final papers = <PaperRecord>[];
    for (final raw in items.whereType<Map>()) {
      final titleValue = raw['title'];
      final title = titleValue is List && titleValue.isNotEmpty
          ? titleValue.first.toString().trim()
          : '';
      if (title.isEmpty) continue;
      final doi = (raw['DOI'] ?? '').toString().trim();
      final authorItems = raw['author'] as List? ?? const [];
      final authors = authorItems
          .whereType<Map>()
          .map((author) {
            final given = (author['given'] ?? '').toString().trim();
            final family = (author['family'] ?? '').toString().trim();
            return '$given $family'.trim();
          })
          .where((name) => name.isNotEmpty)
          .take(4)
          .toList();
      final venueValue = raw['container-title'];
      final venue = venueValue is List && venueValue.isNotEmpty
          ? venueValue.first.toString().trim()
          : '';
      final dateParts =
          ((raw['published'] as Map?)?['date-parts'] as List? ?? const []);
      final firstDate = dateParts.isNotEmpty && dateParts.first is List
          ? dateParts.first as List
          : const [];
      final year = firstDate.isNotEmpty && firstDate.first is num
          ? (firstDate.first as num).toInt()
          : null;
      papers.add(
        PaperRecord(
          title: title,
          year: year,
          authors: authors,
          venue: venue,
          doi: doi,
          url: (raw['URL'] ?? '').toString().trim(),
          sourceName: 'Crossref',
        ),
      );
    }
    return papers;
  }

  Future<bool> verifyDoiWithCrossref({
    required String doi,
    required bool userConfirmed,
  }) async {
    final cleaned = doi.trim().replaceFirst(
      RegExp(r'^https?://doi\.org/', caseSensitive: false),
      '',
    );
    if (cleaned.isEmpty) return false;

    final uri = Uri.https(
      'api.crossref.org',
      '/works/${Uri.encodeComponent(cleaned)}',
    );
    final response = await egressGate.send(
      EgressRequest(
        method: 'GET',
        uri: uri,
        purpose: EgressPurpose.doiLookup,
        headers: const {
          'User-Agent': 'IPClinic/1.0 (campus research assistant)',
        },
        payloadPreview: cleaned,
        userConfirmed: userConfirmed,
      ),
    );
    return response.statusCode == 200;
  }

  /// Reconstructs OpenAlex's `abstract_inverted_index` into compact plain text.
  static String _reconstructAbstract(dynamic rawIndex, {int maxChars = 480}) {
    if (rawIndex is! Map) return '';
    final positions = <int, String>{};
    rawIndex.forEach((word, idxs) {
      if (idxs is List) {
        for (final pos in idxs) {
          if (pos is int) positions[pos] = word.toString();
        }
      }
    });
    if (positions.isEmpty) return '';
    final sortedKeys = positions.keys.toList()..sort();
    final text = sortedKeys.map((k) => positions[k]!).join(' ').trim();
    if (text.length <= maxChars) return text;
    return '${text.substring(0, maxChars).trim()}...';
  }
}
