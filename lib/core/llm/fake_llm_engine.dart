import 'dart:convert';

import 'llm_engine.dart';
import 'model_manifest.dart';

/// Deterministic fake engine used in automated tests and demo/offline preview
/// when no `.litertlm` weights file is loaded on device.
class FakeLlmEngine implements LlmEngine {
  FakeLlmEngine({this.rawOverride});

  /// Optional override returned verbatim (useful for guardrail retry tests).
  final String? Function(LlmRequest request, int callCount)? rawOverride;

  ModelSpec? _activeModel;
  Duration? _lastLoadDuration;
  int _callCount = 0;

  @override
  String get engineName => 'Preview (Simulated)';

  @override
  bool get isLoaded => _activeModel != null;

  @override
  ModelSpec? get activeModel => _activeModel;

  @override
  Duration? get lastLoadDuration => _lastLoadDuration;

  @override
  Future<void> loadModel({
    required ModelSpec spec,
    required String localFilePath,
    LlmBackend backend = LlmBackend.auto,
  }) async {
    _activeModel = spec;
    _lastLoadDuration = const Duration(milliseconds: 120);
  }

  @override
  Future<LlmResponse> generate(LlmRequest request) async {
    _callCount += 1;
    final sw = Stopwatch()..start();
    final override = rawOverride?.call(request, _callCount);
    final raw = override ?? jsonEncode(_buildSampleOutput(request.stageId));
    sw.stop();

    final estTokens = (raw.length / 4).round();
    return LlmResponse(
      rawText: raw,
      metrics: LlmMetrics(
        elapsed: sw.elapsed,
        timeToFirstToken: const Duration(milliseconds: 10),
        outputChars: raw.length,
        estimatedTokens: estTokens,
        tokensPerSecond: 42.0,
        backendUsed: 'simulated',
        isFake: true,
      ),
    );
  }

  @override
  Future<void> unload() async {
    _activeModel = null;
  }

  Map<String, dynamic> _buildSampleOutput(String stageId) {
    switch (stageId) {
      case 'clarify':
        return {
          'restatement':
              'Draft restatement based on the submitted idea description. Please verify wording and missing technical parameters.',
          'problem':
              'Problem summary extracted from user input; affected users and operating conditions should be confirmed.',
          'solution':
              'High-level description of the proposed approach without adding unstated components.',
          'technical_effect':
              'Potential technical effect to verify experimentally against a named baseline.',
          'concepts': [
            {
              'concept': 'Core mechanism',
              'synonyms': ['primary module', 'active unit', 'proposed method'],
            },
            {
              'concept': 'Target context',
              'synonyms': ['operating environment', 'use case', 'deployment setting'],
            },
            {
              'concept': 'Measured outcome',
              'synonyms': ['performance metric', 'observed change', 'comparison baseline'],
            },
          ],
          'search_queries': [
            '("core mechanism" OR "primary module") AND ("target context")',
            '("proposed method") AND ("comparison baseline")',
            '("active unit") AND ("observed change")',
          ],
          'unclear_points': [
            'Exact comparison baseline and test conditions are not yet specified.',
            'Confirm whether any public demo, poster, or repository commit has occurred.',
          ],
        };
      case 'literature':
        return {
          'themes': [
            'Existing approaches addressing the stated technical problem.',
            'Methods evaluated under comparable constraints.',
          ],
          'gaps_to_verify': [
            'Whether prior academic work covers the exact operating conditions described.',
            'Whether trade-offs in cost, complexity, or reliability remain unaddressed.',
          ],
          'closest_papers': [],
          'coverage_note':
              'Local-only preview: no OpenAlex search was performed. Only user-supplied references (if any) are included.',
        };
      case 'priorart':
        return {
          'classification_codes_to_verify': [
            'Verify relevant IPC/CPC subgroup codes using keyword search on Espacenet.',
          ],
          'boolean_queries': [
            '("core mechanism" OR "primary module") AND ("target context")',
            '("proposed method") AND ("technical effect")',
            '("operating environment") AND ("baseline")',
          ],
          'what_to_look_for': [
            'Claims describing the same structural combination or workflow steps.',
            'Earlier academic disclosures, theses, or open-source releases predating filing.',
          ],
        };
      case 'market':
        return {
          'user_segments': [
            'Primary campus or early-stage users experiencing the stated problem.',
            'Institutional buyers or labs evaluating practical alternatives.',
          ],
          'alternatives': [
            'Current manual workflow or existing commercial tools named by the user.',
          ],
          'demand_signals_to_check': [
            'Willingness of target users to run a short pilot.',
            'Recurring pain frequency documented during user interviews.',
          ],
          'barriers': [
            'Switching effort from existing tools.',
            'Standards, safety, or institutional approval requirements to verify.',
          ],
          'business_models': [
            'Licensing to an industry partner or university spin-out.',
            'Direct service or product offering (validate after IP review).',
          ],
          'questions_to_ask': [
            'How are target users solving this today and what fails most often?',
            'Who controls the budget and approval process for adoption?',
          ],
        };
      case 'significance':
        return {
          'why_it_matters':
              'Potentially improves how the target group handles the stated problem, subject to real-world validation.',
          'who_benefits': [
            'End users experiencing the problem directly.',
            'Researchers or institutions supporting deployment.',
          ],
          'un_sdgs': [
            'SDG 9: Industry, Innovation and Infrastructure (verify fit)',
          ],
          'policy_areas_to_verify': [
            'Applicable national safety, data, or institutional IP guidelines.',
          ],
          'impact_measures': [
            'Reliability, usability, or efficiency compared with a documented baseline.',
          ],
          'unintended_effects': [
            'Accessibility gaps if deployment depends on specialized hardware or training.',
          ],
        };
      case 'risks':
        return {
          'section_3_checklist': [
            {
              'clause': '3(a)',
              'label': 'Frivolous or against natural laws',
              'status': 'unlikely',
              'reason': 'Appears grounded in plausible engineering principles; verify with an expert.',
            },
            {
              'clause': '3(b)',
              'label': 'Public order, morality, health or environment',
              'status': 'unclear',
              'reason': 'Safety and environmental impact details are not yet documented.',
            },
            {
              'clause': '3(c)',
              'label': 'Mere discovery or abstract theory',
              'status': 'unclear',
              'reason': 'Confirm the concrete technical implementation beyond an abstract concept.',
            },
            {
              'clause': '3(d)',
              'label': 'New form or use of known substance without enhanced efficacy',
              'status': 'unclear',
              'reason': 'Needs confirmation of whether known substances or comparative data apply.',
            },
            {
              'clause': '3(e)',
              'label': 'Mere admixture',
              'status': 'unclear',
              'reason': 'If combining known parts/materials, document any synergistic technical effect.',
            },
            {
              'clause': '3(f)',
              'label': 'Mere rearrangement of known devices',
              'status': 'possible',
              'reason': 'Verify whether components interact to produce a new combined technical function.',
            },
            {
              'clause': '3(h)',
              'label': 'Agriculture or horticulture method',
              'status': 'unclear',
              'reason': 'Confirm whether the process falls outside agricultural/horticultural methods.',
            },
            {
              'clause': '3(i)',
              'label': 'Medical or surgical treatment method',
              'status': 'unclear',
              'reason': 'Confirm no diagnosis/treatment method on humans or animals is claimed.',
            },
            {
              'clause': '3(j)',
              'label': 'Plants, animals, seeds, biological processes',
              'status': 'unclear',
              'reason': 'Check applicability if any biological materials are involved.',
            },
            {
              'clause': '3(k)',
              'label': 'Maths, business method, software per se, algorithm',
              'status': 'possible',
              'reason': 'If software/AI is central, describe its concrete technical effect and system interaction.',
            },
            {
              'clause': '3(m)',
              'label': 'Mental act or game scheme',
              'status': 'unlikely',
              'reason': 'Does not appear to be purely a mental act or game rule.',
            },
            {
              'clause': '3(p)',
              'label': 'Traditional knowledge',
              'status': 'unclear',
              'reason': 'Verify whether any element draws on traditional knowledge or TKDL records.',
            },
          ],
          'technical_risks': [
            'Performance outside controlled lab conditions is not yet verified.',
          ],
          'weak_points_with_fixes': [
            {
              'weak_point': 'Missing comparison against a baseline.',
              'fix': 'Record repeatable test measurements against the closest existing method.',
            },
          ],
          'ethics': [
            'Check institutional ethics, biosafety, or data-privacy approvals before testing.',
          ],
          'fto_pointers': [
            'Review third-party component licences, datasets, and active patents before commercial use.',
          ],
        };
      case 'review':
        return {
          'reference_check_note':
              'Local-only preview: Crossref verification was skipped because no network request is allowed in Local only mode.',
          'unsupported_or_overconfident_claims': [
            'Avoid claiming uniqueness or market success before completing prior-art search and user testing.',
          ],
          'missing_information': [
            'Baseline comparison data.',
            'Exact dates of any public disclosures (posters, repos, talks, papers).',
            'Contributor roles and third-party software/dataset licences.',
          ],
          'confidence': 'low',
        };
      case 'polish':
        return {
          'title': 'Draft Working Title (review before filing)',
          'problem': 'Confirmed problem statement from intake.',
          'solution': 'Confirmed solution overview from intake.',
          'technical_effect': 'Documented technical effect to verify experimentally.',
          'what_may_be_new': [
            'Candidate distinguishing aspects to review with an IP professional.',
          ],
          'keywords': ['innovation', 'technical effect', 'prototype'],
          'disclosure_status': 'Confirm whether any public disclosure has occurred.',
          'before_filing_checklist': [
            'Complete prior-art search across Google Patents, Lens, Espacenet, and Indian patent search.',
            'Confirm co-inventors, supervisor, funding, and institutional IP policy obligations.',
            'List all software, hardware, and dataset licences used.',
            'Review draft with a qualified IP expert before any public disclosure.',
          ],
        };
      default:
        return {};
    }
  }
}
