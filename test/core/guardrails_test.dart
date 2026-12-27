import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/core/guardrails/guardrails.dart';
import 'package:ip_clinic/core/llm/fake_llm_engine.dart';
import 'package:ip_clinic/core/llm/llm_engine.dart';
import 'package:ip_clinic/core/llm/model_manifest.dart';

void main() {
  test('extractJsonObject parses fenced and prose-wrapped JSON', () {
    const raw = 'Here is the result:\n```json\n{"a": 1, "b": "ok"}\n```';
    final parsed = Guardrails.extractJsonObject(raw);
    expect(parsed, isNotNull);
    expect(parsed!['a'], 1);
    expect(parsed['b'], 'ok');
  });

  test('scrubs unsupported money/percent/market figures but preserves 3(k) & SDG 9', () {
    final data = <String, dynamic>{
      'summary':
          'Market is \$5 billion with 45% growth under Section 3(k) and SDG 9.',
    };
    final warnings = Guardrails.sanitizeStageOutput(
      stageId: 'market',
      data: data,
      userInputText: 'Solar grain probe for campus labs',
      allowedReferences: const [],
      requiredKeys: const ['summary'],
    );
    final summary = data['summary'] as String;
    expect(summary, contains('[figure removed — not in input]'));
    expect(summary, contains('Section 3(k)'));
    expect(summary, contains('SDG 9'));
    expect(summary, isNot(contains('\$5 billion')));
    expect(summary, isNot(contains('45%')));
    expect(data['disclaimer'], kMandatoryDisclaimer);
    expect(warnings, isNotEmpty);
  });

  test('strips unverified citations not backed by allowedReferences', () {
    final data = <String, dynamic>{
      'closest_papers': ['Invented Paper 2025', 'Known Paper DOI:10.1000/xyz'],
    };
    final warnings = Guardrails.sanitizeStageOutput(
      stageId: 'literature',
      data: data,
      userInputText: 'test',
      allowedReferences: const ['10.1000/xyz'],
      requiredKeys: const ['closest_papers'],
    );
    expect(data['closest_papers'], ['Known Paper DOI:10.1000/xyz']);
    expect(warnings.any((w) => w.contains('unverified citation')), isTrue);
  });

  test('defaults unassessed Section 3 clauses to unclear', () {
    final data = <String, dynamic>{
      'section_3_checklist': [
        {
          'clause': '3(k)',
          'label': 'Software per se',
          'status': 'possible',
          'reason': 'AI software component present.',
        },
      ],
    };
    Guardrails.sanitizeStageOutput(
      stageId: 'risks',
      data: data,
      userInputText: 'AI summarizer',
      allowedReferences: const [],
      requiredKeys: const ['section_3_checklist'],
    );
    final list = data['section_3_checklist'] as List;
    expect(list.length, kSection3Clauses.length);
    final kItem = list.firstWhere((e) => e['clause'] == '3(k)');
    final aItem = list.firstWhere((e) => e['clause'] == '3(a)');
    expect(kItem['status'], 'possible');
    expect(aItem['status'], 'unclear');
  });

  test('runValidatedStage retries once on invalid JSON', () async {
    final engine = FakeLlmEngine(
      rawOverride: (_, callCount) =>
          callCount == 1 ? 'not json at all' : '{"restatement":"ok"}',
    );
    await engine.loadModel(spec: ModelCatalog.gemma4E2b, localFilePath: 'fake');
    final result = await Guardrails.runValidatedStage(
      engine: engine,
      request: const LlmRequest(
        stageId: 'clarify',
        systemPrompt: 'sys',
        userDataPrompt: 'data',
      ),
      requiredKeys: const ['restatement'],
      userInputText: 'data',
    );
    expect(result.retried, isTrue);
    expect(result.data['restatement'], 'ok');
  });

  test('chunkDocument splits long input cleanly', () {
    final longText = List.generate(40, (i) => 'Line $i: some technical note.').join('\n');
    final chunks = Guardrails.chunkDocument(longText, maxChunkChars: 300);
    expect(chunks.length, greaterThan(2));
    expect(chunks.every((c) => c.length <= 320), isTrue);
  });

  test('buildPatentSearchLinks creates deterministic URLs', () {
    final links = Guardrails.buildPatentSearchLinks(['solar', 'grain moisture']);
    expect(links.keys, containsAll(['Google Patents', 'The Lens', 'Espacenet', 'Indian Patent Search']));
    expect(links['Google Patents'], contains('patents.google.com'));
  });
}
