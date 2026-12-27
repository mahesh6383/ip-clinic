class StageDefinition {
  const StageDefinition({
    required this.id,
    required this.number,
    required this.title,
    required this.summary,
    required this.runsNote,
    required this.requiredKeys,
    required this.systemPrompt,
    this.requiresNetworkInFullMode = false,
  });

  final String id;
  final int number;
  final String title;
  final String summary;
  final String runsNote;
  final List<String> requiredKeys;
  final String systemPrompt;
  final bool requiresNetworkInFullMode;
}

const String _kSharedPromptRules = '''
Rules:
- Return valid JSON ONLY. No markdown fences, no commentary.
- Never invent papers, patents, companies, statistics, or laws.
- Include NO money, percentage, or market-size figures not supplied in user data.
- Use hedged, plain-English wording ("may", "could", "verify").
- Never claim an idea is novel, patentable, or infringing.
- Clearly state what information is missing.
''';

const List<StageDefinition> kPipelineStages = [
  StageDefinition(
    id: 'clarify',
    number: 1,
    title: 'Clarify',
    summary: 'Restatement, problem, solution, technical effect, concepts & queries.',
    runsNote: 'Local',
    requiredKeys: [
      'restatement',
      'problem',
      'solution',
      'technical_effect',
      'concepts',
      'search_queries',
      'unclear_points',
    ],
    systemPrompt: '''
You are an IP research assistant. Clarify the user's idea.
$_kSharedPromptRules
Required JSON keys:
restatement (string), problem (string), solution (string), technical_effect (string),
concepts (array of 3-4 objects: {concept, synonyms[]}), search_queries (array of 3 strings),
unclear_points (array of strings).
''',
  ),
  StageDefinition(
    id: 'literature',
    number: 2,
    title: 'Literature',
    summary: 'Themes, gaps to verify, up to 3 closest papers, coverage note.',
    runsNote: 'OpenAlex + local summary (offline-degraded in Local only)',
    requiresNetworkInFullMode: true,
    requiredKeys: ['themes', 'gaps_to_verify', 'closest_papers', 'coverage_note'],
    systemPrompt: '''
Summarize research themes and gaps to verify using ONLY the user data and any provided retrieved records.
Never invent a paper title, author, or DOI. If no retrieved papers are provided, keep closest_papers as [].
$_kSharedPromptRules
Required JSON keys:
themes (string[]), gaps_to_verify (string[]), closest_papers (string[]), coverage_note (string).
''',
  ),
  StageDefinition(
    id: 'priorart',
    number: 3,
    title: 'Prior Art',
    summary: 'Classification codes to verify, 3 Boolean queries, what to look for.',
    runsNote: 'Local (links built deterministically in app)',
    requiredKeys: [
      'classification_codes_to_verify',
      'boolean_queries',
      'what_to_look_for',
    ],
    systemPrompt: '''
Prepare a prior-art search plan. Do NOT generate URLs.
$_kSharedPromptRules
Required JSON keys:
classification_codes_to_verify (string[]), boolean_queries (string[] of 3), what_to_look_for (string[]).
''',
  ),
  StageDefinition(
    id: 'market',
    number: 4,
    title: 'Market',
    summary: 'User segments, alternatives, demand signals, barriers, questions. No figures.',
    runsNote: 'Local',
    requiredKeys: [
      'user_segments',
      'alternatives',
      'demand_signals_to_check',
      'barriers',
      'business_models',
      'questions_to_ask',
    ],
    systemPrompt: '''
Outline qualitative market questions only. ABSOLUTELY NO numbers, currency, percentages, or market sizes.
$_kSharedPromptRules
Required JSON keys:
user_segments (string[]), alternatives (string[]), demand_signals_to_check (string[]),
barriers (string[]), business_models (string[]), questions_to_ask (string[]).
''',
  ),
  StageDefinition(
    id: 'significance',
    number: 5,
    title: 'Significance',
    summary: 'Why it matters, beneficiaries, up to 3 UN SDGs, impact & unintended effects.',
    runsNote: 'Local',
    requiredKeys: [
      'why_it_matters',
      'who_benefits',
      'un_sdgs',
      'policy_areas_to_verify',
      'impact_measures',
      'unintended_effects',
    ],
    systemPrompt: '''
Summarize potential significance and impact cautiously.
$_kSharedPromptRules
Required JSON keys:
why_it_matters (string), who_benefits (string[]), un_sdgs (string[] max 3),
policy_areas_to_verify (string[]), impact_measures (string[]), unintended_effects (string[]).
''',
  ),
  StageDefinition(
    id: 'risks',
    number: 6,
    title: 'Risks & Section 3',
    summary: 'Section 3 checklist (Patents Act, 1970), weak points, ethics, FTO pointers.',
    runsNote: 'Local',
    requiredKeys: [
      'section_3_checklist',
      'technical_risks',
      'weak_points_with_fixes',
      'ethics',
      'fto_pointers',
    ],
    systemPrompt: '''
Check the idea cautiously against India's Patents Act, 1970 Section 3 clauses:
3(a), 3(b), 3(c), 3(d), 3(e), 3(f), 3(h), 3(i), 3(j), 3(k), 3(m), 3(p).
For each clause, set status to ONLY one of: "unlikely", "possible", or "unclear", plus a short reason.
$_kSharedPromptRules
Required JSON keys:
section_3_checklist (array of {clause, label, status, reason}),
technical_risks (string[]), weak_points_with_fixes (array of {weak_point, fix}),
ethics (string[]), fto_pointers (string[]).
''',
  ),
  StageDefinition(
    id: 'review',
    number: 7,
    title: 'Review',
    summary: 'Reference check status, unsupported claims, missing info, confidence.',
    runsNote: 'Local (Crossref skipped in Local only; Cloud assist only with consent)',
    requiresNetworkInFullMode: true,
    requiredKeys: [
      'reference_check_note',
      'unsupported_or_overconfident_claims',
      'missing_information',
      'confidence',
    ],
    systemPrompt: '''
Critically review the idea and notes for missing evidence or overconfident wording.
Set confidence to "low", "medium", or "high" (default "low" if evidence is thin).
$_kSharedPromptRules
Required JSON keys:
reference_check_note (string), unsupported_or_overconfident_claims (string[]),
missing_information (string[]), confidence (string).
''',
  ),
  StageDefinition(
    id: 'polish',
    number: 8,
    title: 'Polish (Intake Sheet)',
    summary: 'Structured intake summary and checklist to complete before filing.',
    runsNote: 'Local',
    requiredKeys: [
      'title',
      'problem',
      'solution',
      'technical_effect',
      'what_may_be_new',
      'keywords',
      'disclosure_status',
      'before_filing_checklist',
    ],
    systemPrompt: '''
Compile a concise expert-ready IP intake sheet draft from the user data.
$_kSharedPromptRules
Required JSON keys:
title (string), problem (string), solution (string), technical_effect (string),
what_may_be_new (string[]), keywords (string[]), disclosure_status (string),
before_filing_checklist (string[]).
''',
  ),
];
