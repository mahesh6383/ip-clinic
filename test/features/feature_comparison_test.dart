import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/core/research/research_client.dart';
import 'package:ip_clinic/features/comparison/feature_comparison.dart';

void main() {
  test('paper source records the exact text scope available offline', () {
    final withAbstract = ComparisonSource.fromPaper(
      const PaperRecord(
        title: 'Sensor calibration',
        year: 2025,
        authors: ['A. Rao'],
        venue: 'Journal',
        doi: '10.1000/example',
        url: 'https://doi.org/10.1000/example',
        abstractText: 'A low power sensor measures grain moisture.',
      ),
    );
    expect(withAbstract.scope, ComparisonScope.abstract);
    expect(withAbstract.text, contains('measures grain moisture'));

    final titleOnly = ComparisonSource.fromPaper(
      const PaperRecord(
        title: 'Sensor calibration',
        year: null,
        authors: [],
        venue: '',
        doi: '',
        url: '',
      ),
    );
    expect(titleOnly.scope, ComparisonScope.title);
    expect(titleOnly.text, 'Sensor calibration');
  });

  test('feature comparison requires four to eight user-confirmed features', () {
    const source = ComparisonSource(
      id: 'patent:1',
      kind: 'patent',
      title: 'Test patent',
      number: 'IN 1',
      link: 'https://example.org/patent',
      citation: 'IN 1 — Test patent',
      text: 'A low power grain moisture sensor.',
      scope: ComparisonScope.fullText,
    );
    final three = FeatureComparison(
      features: List.generate(
        3,
        (i) =>
            ComparisonFeature(id: 'f$i', text: 'Feature $i', confirmed: true),
      ),
      sources: const [source],
    );
    expect(three.canCompare, isFalse);

    final four = FeatureComparison(
      features: List.generate(
        4,
        (i) =>
            ComparisonFeature(id: 'f$i', text: 'Feature $i', confirmed: true),
      ),
      sources: const [source],
    );
    expect(four.canCompare, isTrue);
    expect(
      four
          .copyWith(
            features: [
              ...four.features,
              const ComparisonFeature(
                id: 'f4',
                text: 'Feature 4',
                confirmed: false,
              ),
            ],
          )
          .canCompare,
      isFalse,
    );
  });

  test('keyword matching returns and ranks candidate passages locally', () {
    final candidates = KeywordPassageMatcher.find(
      'low power grain moisture sensor',
      'The cabinet has a painted door. A low power sensor measures grain moisture. '
          'A power efficient grain sensor records moisture readings.',
    );
    expect(candidates, hasLength(2));
    expect(candidates.first.text, contains('low power sensor'));
    expect(
      candidates.first.matchedTerms,
      containsAll(['power', 'grain', 'moisture', 'sensor']),
    );
  });

  test('found and partly cells require exact source passages', () {
    final comparison = FeatureComparison(
      features: const [
        ComparisonFeature(
          id: 'f1',
          text: 'Grain moisture sensor',
          confirmed: true,
        ),
      ],
      sources: const [
        ComparisonSource(
          id: 'p1',
          kind: 'patent',
          title: 'Patent',
          number: 'IN 1',
          link: 'https://example.org/patent',
          citation: 'IN 1 — Patent',
          text: 'A low power sensor measures grain moisture.',
          scope: ComparisonScope.fullText,
        ),
      ],
    );
    expect(
      () => comparison.updateCell(
        featureId: 'f1',
        sourceId: 'p1',
        status: ComparisonCellStatus.found,
        confirmedPassage: 'A made up passage.',
      ),
      throwsArgumentError,
    );
    final found = comparison.updateCell(
      featureId: 'f1',
      sourceId: 'p1',
      status: ComparisonCellStatus.found,
      confirmedPassage: 'A low power sensor measures grain moisture.',
    );
    expect(found.cellFor('f1', 'p1').status, ComparisonCellStatus.found);
    expect(found.exportRows.single.scope, 'Full text');
    expect(
      found.exportRows.single.passage,
      'A low power sensor measures grain moisture.',
    );
  });

  test('not found and not checked remain separate and serializable', () {
    final base = FeatureComparison(
      features: const [
        ComparisonFeature(
          id: 'f1',
          text: 'grain moisture sensor',
          confirmed: true,
        ),
      ],
      sources: const [
        ComparisonSource(
          id: 'p1',
          kind: 'paper',
          title: 'Paper',
          number: '',
          link: '',
          citation: 'Paper',
          text: 'The source describes a power converter.',
          scope: ComparisonScope.abstract,
        ),
      ],
    );
    final notFound = base.updateCell(
      featureId: 'f1',
      sourceId: 'p1',
      status: ComparisonCellStatus.notFoundInText,
    );
    expect(
      notFound.cellFor('f1', 'p1').status,
      ComparisonCellStatus.notFoundInText,
    );
    expect(base.cellFor('f1', 'p1').status, ComparisonCellStatus.notChecked);
    final restored = FeatureComparison.fromJson(notFound.toJson());
    expect(
      restored.cellFor('f1', 'p1').status,
      ComparisonCellStatus.notFoundInText,
    );
    expect(restored.exportRows.single.status, 'Not found in text checked');
  });
}
