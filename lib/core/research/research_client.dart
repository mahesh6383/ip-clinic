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
    this.verifiedByCrossref = false,
  });

  final String title;
  final int? year;
  final List<String> authors;
  final String venue;
  final String doi;
  final String url;
  final bool verifiedByCrossref;

  String toCitationLine() {
    final authorStr = authors.isEmpty ? 'Unknown authors' : authors.take(3).join(', ');
    final yr = year != null ? ' ($year)' : '';
    final doiPart = doi.isNotEmpty ? ' — DOI: $doi' : '';
    return '$title — $authorStr$yr$doiPart';
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'year': year,
        'authors': authors,
        'venue': venue,
        'doi': doi,
        'url': url,
        'verifiedByCrossref': verifiedByCrossref,
      };

  factory PaperRecord.fromJson(Map<String, dynamic> json) => PaperRecord(
        title: json['title'] as String? ?? '',
        year: json['year'] as int?,
        authors: List<String>.from(json['authors'] as List? ?? const []),
        venue: json['venue'] as String? ?? '',
        doi: json['doi'] as String? ?? '',
        url: json['url'] as String? ?? '',
        verifiedByCrossref: json['verifiedByCrossref'] as bool? ?? false,
      );

  PaperRecord copyWith({bool? verifiedByCrossref}) => PaperRecord(
        title: title,
        year: year,
        authors: authors,
        venue: venue,
        doi: doi,
        url: url,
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
      'select': 'title,publication_year,doi,authorships,primary_location',
    });

    final response = await egressGate.send(
      EgressRequest(
        method: 'GET',
        uri: uri,
        purpose: EgressPurpose.keywordSearch,
        headers: const {'User-Agent': 'IPClinic/1.0 (campus research assistant)'},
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
      final doi = rawDoi.replaceFirst(RegExp(r'^https?://doi\.org/', caseSensitive: false), '');
      final authors = (raw['authorships'] as List? ?? const [])
          .whereType<Map>()
          .map((a) => ((a['author'] as Map?)?['display_name'] ?? '').toString().trim())
          .where((n) => n.isNotEmpty)
          .take(4)
          .toList();
      final venue = (((raw['primary_location'] as Map?)?['source'] as Map?)?['display_name'] ?? '')
          .toString()
          .trim();
      papers.add(
        PaperRecord(
          title: title,
          year: raw['publication_year'] as int?,
          authors: authors,
          venue: venue,
          doi: doi,
          url: rawDoi.isNotEmpty ? rawDoi : '',
        ),
      );
    }
    return papers;
  }

  Future<bool> verifyDoiWithCrossref({
    required String doi,
    required bool userConfirmed,
  }) async {
    final cleaned = doi
        .trim()
        .replaceFirst(RegExp(r'^https?://doi\.org/', caseSensitive: false), '');
    if (cleaned.isEmpty) return false;

    final uri = Uri.https('api.crossref.org', '/works/${Uri.encodeComponent(cleaned)}');
    final response = await egressGate.send(
      EgressRequest(
        method: 'GET',
        uri: uri,
        purpose: EgressPurpose.doiLookup,
        headers: const {'User-Agent': 'IPClinic/1.0 (campus research assistant)'},
        payloadPreview: cleaned,
        userConfirmed: userConfirmed,
      ),
    );
    return response.statusCode == 200;
  }
}
