import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/core/egress/egress_gate.dart';
import 'package:ip_clinic/core/guardrails/guardrails.dart';
import 'package:ip_clinic/core/research/research_client.dart';
import 'package:ip_clinic/features/intake/idea_models.dart';
import 'package:ip_clinic/features/report/manuscript_formatter.dart';

class _FakeResearchTransport implements EgressTransport {
  int calls = 0;

  @override
  Future<EgressResponse> send(EgressRequest request) async {
    calls += 1;
    if (request.uri.host == 'api.openalex.org') {
      return EgressResponse(
        statusCode: 200,
        body: jsonEncode({
          'results': [
            {
              'title': 'Solar Grain Moisture Sensing Review',
              'publication_year': 2025,
              'doi': 'https://doi.org/10.1000/grain-2025',
              'authorships': [
                {
                  'author': {'display_name': 'A. Rao'},
                },
              ],
              'primary_location': {
                'source': {'display_name': 'AgriSensors Journal'},
              },
              'abstract_inverted_index': {
                'Solar': [0],
                'moisture': [1],
                'sensing': [2],
                'for': [3],
                'grain.': [4],
              },
            },
          ],
        }),
      );
    }
    if (request.uri.host == 'api.crossref.org' &&
        request.uri.path == '/works') {
      return EgressResponse(
        statusCode: 200,
        body: jsonEncode({
          'message': {
            'items': [
              {
                'title': ['Solar Grain Moisture Sensing Review'],
                'DOI': '10.1000/grain-2025',
                'URL': 'https://doi.org/10.1000/grain-2025',
                'author': [
                  {'given': 'A.', 'family': 'Rao'},
                ],
                'published': {
                  'date-parts': [
                    [2025],
                  ],
                },
                'container-title': ['AgriSensors Journal'],
              },
              {
                'title': ['Low-Cost Grain Storage Monitoring'],
                'DOI': '10.1000/storage-2024',
                'author': [
                  {'given': 'M.', 'family': 'Singh'},
                ],
                'published': {
                  'date-parts': [
                    [2024],
                  ],
                },
                'container-title': ['Rural Systems'],
              },
            ],
          },
        }),
      );
    }
    return const EgressResponse(statusCode: 200, body: '{}');
  }
}

void main() {
  test('ResearchClient is blocked in Local only mode', () async {
    final transport = _FakeResearchTransport();
    final gate = EgressGate(
      initialMode: PrivacyMode.localOnly,
      transport: transport,
    );
    final client = ResearchClient(egressGate: gate);

    await expectLater(
      client.searchOpenAlex(keywords: 'solar grain', userConfirmed: true),
      throwsA(isA<EgressBlockedException>()),
    );
    await expectLater(
      client.searchCrossref(keywords: 'solar grain', userConfirmed: true),
      throwsA(isA<EgressBlockedException>()),
    );
    expect(transport.calls, 0);
  });

  test(
    'ResearchClient fetches OpenAlex papers & verifies DOI in Search mode',
    () async {
      final transport = _FakeResearchTransport();
      final gate = EgressGate(
        initialMode: PrivacyMode.search,
        transport: transport,
      );
      final client = ResearchClient(egressGate: gate);

      final papers = await client.searchOpenAlex(
        keywords: 'solar grain moisture',
        userConfirmed: true,
      );
      expect(papers.length, 1);
      expect(papers.first.doi, '10.1000/grain-2025');
      expect(papers.first.authors, ['A. Rao']);
      expect(papers.first.abstractText, 'Solar moisture sensing for grain.');

      final ok = await client.verifyDoiWithCrossref(
        doi: papers.first.doi,
        userConfirmed: true,
      );
      expect(ok, isTrue);
      expect(transport.calls, 2);
    },
  );

  test(
    'ResearchClient searches Crossref with reviewed keywords and labels source',
    () async {
      final transport = _FakeResearchTransport();
      final gate = EgressGate(
        initialMode: PrivacyMode.search,
        transport: transport,
      );
      final client = ResearchClient(egressGate: gate);

      final papers = await client.searchCrossref(
        keywords: 'solar grain moisture',
        userConfirmed: true,
      );

      expect(papers.length, 2);
      expect(papers.first.sourceName, 'Crossref');
      expect(papers.first.doi, '10.1000/grain-2025');
      expect(papers.first.year, 2025);
      expect(papers.first.authors, ['A. Rao']);
      expect(gate.log.single.payloadPreview, 'solar grain moisture');
      expect(gate.log.single.uri, contains('api.crossref.org/works'));
    },
  );

  test(
    'ManuscriptFormatter includes disclaimer, intake & retrieved citations',
    () {
      final idea = IdeaInput(
        kind: 'device',
        workingTitle: 'Solar Grain Probe',
        problem: 'High post-harvest grain loss.',
        solution: 'Passive capacitive solar probe.',
      );
      const paper = PaperRecord(
        title: 'Solar Grain Moisture Sensing Review',
        year: 2025,
        authors: ['A. Rao'],
        venue: 'AgriSensors Journal',
        doi: '10.1000/grain-2025',
        url: 'https://doi.org/10.1000/grain-2025',
        verifiedByCrossref: true,
      );

      final draft = ManuscriptFormatter.buildDraft(
        idea: idea,
        stageResults: const {},
        retrievedPapers: const [paper],
      );
      expect(draft, contains(kMandatoryDisclaimer));
      expect(draft, contains('Solar Grain Probe'));
      expect(draft, contains('10.1000/grain-2025'));
      expect(draft, contains('[Crossref verified]'));
      expect(draft, contains('Section 3'));
    },
  );
}
