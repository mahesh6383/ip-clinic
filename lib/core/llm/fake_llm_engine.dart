import 'dart:convert';

import 'llm_engine.dart';
import 'model_manifest.dart';

/// Deterministic fake engine used in automated tests and demo/offline preview.
class FakeLlmEngine implements LlmEngine {
  FakeLlmEngine({this.rawOverride});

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
  Future<LlmResponse> generate(LlmRequest request, {void Function(String chunk)? onChunk}) async {
    _callCount += 1;
    final sw = Stopwatch()..start();
    final override = rawOverride?.call(request, _callCount);
    final raw = override ?? jsonEncode(_buildSampleOutput(request.stageId));
    if (onChunk != null) {
      for (var i = 0; i < raw.length; i += 24) {
        onChunk(raw.substring(i, (i + 24).clamp(0, raw.length)));
      }
    }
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
      case 'quick_assist':
        return {
          'summary': 'This is a short draft summary for review.',
          'missing_info': ['State the measurable technical effect.'],
        };
      case 'clarify':
        return {
          'restatement':
              'This idea aims to solve a practical problem using a focused technical approach. Clarifying the baseline and measurable effect will strengthen the disclosure brief.',
          'problem': 'Users lack a simple, reliable way to solve the stated problem today.',
          'solution': 'A targeted system or method implementing the core approach described in the idea.',
          'technical_effect': 'Potential improvement in reliability, speed, or usability (to verify experimentally).',
          'concepts': [
            {
              'name': 'Core mechanism',
              'terms': ['active unit', 'primary method', 'proposed system'],
            },
            {
              'name': 'Target problem',
              'terms': ['operating challenge', 'baseline limitation'],
            },
            {
              'name': 'Operating context',
              'terms': ['deployment setting', 'student lab', 'field use'],
            },
          ],
          'queries': [
            'low cost sensor moisture monitoring',
            'offline document summarization mobile',
            'automated technical disclosure analysis',
          ],
          'clarity_flags': [
            {
              'issue': 'Baseline comparison is missing.',
              'ask': 'What existing tool or method does this improve upon, and how did you measure it?',
            },
            {
              'issue': 'Key technical parts are high level.',
              'ask': 'What are the 2-3 main components, steps, or inputs/outputs involved?',
            },
          ],
        };
      case 'literature':
        return {
          'themes': [
            {
              'name': 'Existing technical approaches',
              'summary': 'Prior studies examine similar problems using standard sensing, software, or process methods.',
              'refs': [1],
            },
          ],
          'gaps': [
            {
              'text': 'Whether existing work covers the exact low-cost or offline operating constraints.',
              'refs': [1],
            },
          ],
          'closest': [
            {'ref': 1, 'why': 'Addresses a closely related problem domain — check methodology carefully.'},
          ],
          'coverage_note': 'Verify retrieved references directly; preview mode uses placeholder summaries unless real papers are fetched.',
        };
      case 'priorart':
        return {
          'ipc_hints': [
            {'code': 'G06F', 'meaning': 'Electric digital data processing (verify exact subgroup)', 'confidence': 'low'},
            {'code': 'G01N', 'meaning': 'Investigating or analysing materials (verify fit)', 'confidence': 'low'},
          ],
          'search_strings': [
            {'label': 'Broad technical search', 'query': '("core mechanism" OR "sensor") AND ("monitoring" OR "advisor")'},
            {'label': 'Method + context', 'query': '("offline" OR "low-cost") AND ("portable" OR "mobile")'},
            {'label': 'Problem-focused', 'query': '("baseline limitation" OR "accuracy") AND ("automated")'},
          ],
          'look_for': [
            'Claims describing the same combination of components or steps.',
            'Earlier theses, preprints, or open-source repositories.',
          ],
          'claim_words': ['apparatus', 'method', 'system', 'configured to', 'comprising'],
        };
      case 'market':
        return {
          'segments': [
            {
              'name': 'Campus & early-stage users',
              'need': 'Practical, affordable tools that work reliably without complex setup.',
              'why_they_care': 'Saves time and reduces errors in day-to-day workflows.',
            },
            {
              'name': 'Institutional labs & incubators',
              'need': 'Repeatable, auditable workflows that can be shared with mentors.',
              'why_they_care': 'Improves quality of early-stage project documentation.',
            },
          ],
          'alternatives': [
            {
              'type': 'Manual workflow',
              'examples_to_look_up': 'Spreadsheets, forms, generic note apps',
              'gap': 'Slow and easy to miss key IP or disclosure steps.',
            },
          ],
          'demand_signals_to_check': [
            {'signal': 'Repeat usage in pilot groups', 'where_to_check': 'Campus labs or student clubs'},
          ],
          'adoption_barriers': ['Switching effort from existing tools', 'Trust in data privacy'],
          'business_model_options': ['University licensing', 'Subscription for incubators'],
          'validate_next': [
            'Ask 5 target users how they handle this problem today.',
            'Ask which part takes the most time or fails most often.',
          ],
        };
      case 'significance':
        return {
          'why_it_matters':
              'Making early-stage innovation guidance private and structured may help more students move from rough idea to expert-ready documentation.',
          'who_benefits': ['Student inventors', 'Campus researchers', 'IP mentors'],
          'timeliness': ['Growing interest in privacy-preserving on-device tools to verify'],
          'sdg': [
            {'number': 9, 'goal': 'Industry, Innovation and Infrastructure', 'link': 'Supports early-stage technical innovation.'},
          ],
          'policy_hooks': [
            {'area': 'Institutional IPR policy', 'note': 'Verify current campus filing and ownership rules.'},
          ],
          'impact_to_measure': ['Time to prepare an intake sheet', 'Number of verified prior-art checks logged'],
          'unintended_effects': ['Over-reliance on automated drafts without expert review'],
        };
      case 'risks':
        return {
          'section3': [
            {'id': '3(a)', 'flag': 'unlikely', 'why': 'Grounded in practical engineering concepts; verify details.'},
            {'id': '3(b)', 'flag': 'unclear', 'why': 'Check safety and environmental impacts before deployment.'},
            {'id': '3(c)', 'flag': 'unclear', 'why': 'Ensure concrete implementation is described beyond abstract theory.'},
            {'id': '3(d)', 'flag': 'unclear', 'why': 'Verify whether known substances require comparative efficacy data.'},
            {'id': '3(e)', 'flag': 'unclear', 'why': 'Document synergistic effect if combining known parts or materials.'},
            {'id': '3(f)', 'flag': 'possible', 'why': 'Check whether parts interact to yield a new combined function.'},
            {'id': '3(h)', 'flag': 'unclear', 'why': 'Confirm the claim is not a pure agricultural method.'},
            {'id': '3(i)', 'flag': 'unclear', 'why': 'Confirm no medical/surgical treatment method is claimed.'},
            {'id': '3(j)', 'flag': 'unclear', 'why': 'Check if any biological materials or seeds are involved.'},
            {'id': '3(k)', 'flag': 'possible', 'why': 'For software/AI, highlight the concrete technical effect.'},
            {'id': '3(m)', 'flag': 'unlikely', 'why': 'Not purely a mental act or game scheme.'},
            {'id': '3(p)', 'flag': 'unclear', 'why': 'Check whether any traditional knowledge sources apply.'},
          ],
          'technical_risks': [
            {'risk': 'Unverified field performance', 'mitigation': 'Run repeatable tests against a named baseline.'},
          ],
          'weak_points': [
            {'point': 'High-level description lacks measurable effect', 'fix': 'Add test conditions and observed improvements.'},
          ],
          'ethical_regulatory': ['Check campus ethics, data privacy, and safety approvals.'],
          'freedom_to_operate': ['Review third-party component and dataset licences before commercial use.'],
        };
      case 'review':
        return {
          'issues': [
            {
              'stage': 'clarify',
              'issue': 'Baseline comparison is not yet documented.',
              'severity': 'medium',
              'fix': 'Add the closest existing method and measured difference.',
            },
          ],
          'overconfident_phrases': ['Avoid saying "unique" or "first of its kind" without a full prior-art search.'],
          'missing_info': [
            'Baseline test measurements',
            'Exact public disclosure dates',
            'Contributor roles and third-party licences',
          ],
          'overall_confidence': 'low',
          'confidence_reason': 'Key test data and disclosure dates still need confirmation before filing.',
        };
      case 'polish':
        return {
          'title': 'Draft Invention Disclosure (verify before filing)',
          'problem_statement': 'Confirmed problem statement summarized from the intake brief.',
          'solution_summary': 'Clear high-level description of the proposed technical approach.',
          'technical_effect': 'Potential technical effect to verify experimentally against a baseline.',
          'what_may_be_new': 'Candidate distinguishing features to check against prior art with an IP expert.',
          'keywords': ['innovation', 'technical effect', 'prototype', 'disclosure'],
          'stage_and_disclosure': 'Confirm exact stage and whether any public disclosure occurred.',
          'fill_before_filing': [
            'Complete prior-art search across patent databases',
            'Confirm co-inventors, funding, and institutional IP policy',
            'Attach baseline measurements and licence list',
          ],
        };
      default:
        return {};
    }
  }
}
