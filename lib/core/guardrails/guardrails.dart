import 'dart:convert';

import '../llm/llm_engine.dart';

/// Mandatory disclaimer appended to every report and intake sheet.
const String kMandatoryDisclaimer =
    'Research support only. This is not legal advice, and not a novelty, '
    'patentability, or freedom-to-operate opinion. Verify all legal, technical, '
    'and prior-art points with a qualified IP professional.';

/// Canonical Section 3 checklist clauses (Patents Act, 1970 — paraphrased).
const List<({String clause, String label})> kSection3Clauses = [
  (clause: '3(a)', label: 'Frivolous or against natural laws'),
  (clause: '3(b)', label: 'Public order, morality, health or environment'),
  (clause: '3(c)', label: 'Mere discovery or abstract theory'),
  (
    clause: '3(d)',
    label: 'New form or use of known substance without enhanced efficacy',
  ),
  (clause: '3(e)', label: 'Mere admixture'),
  (clause: '3(f)', label: 'Mere rearrangement of known devices'),
  (clause: '3(h)', label: 'Agriculture or horticulture method'),
  (clause: '3(i)', label: 'Medical or surgical treatment method'),
  (clause: '3(j)', label: 'Plants, animals, seeds, biological processes'),
  (clause: '3(k)', label: 'Maths, business method, software per se, algorithm'),
  (clause: '3(m)', label: 'Mental act or game scheme'),
  (clause: '3(p)', label: 'Traditional knowledge'),
];

class GuardrailResult {
  const GuardrailResult({
    required this.data,
    required this.warnings,
    required this.retried,
    required this.metrics,
  });

  final Map<String, dynamic> data;
  final List<String> warnings;
  final bool retried;
  final LlmMetrics metrics;
}

class Guardrails {
  static final RegExp _jsonFencePattern = RegExp(
    r'```(?:json)?\s*([\s\S]*?)\s*```',
    caseSensitive: false,
  );

  /// Removes currency amounts, percentages, and market-size phrases not present
  /// in [userInputText]. Preserves legal clauses (e.g. `3(k)`), SDG numbers, and dates.
  static final RegExp _moneyPattern = RegExp(
    r'(?:USD|INR|EUR|GBP|Rs\.?|₹|\$|€|£)\s?\d[\d,]*(?:\.\d+)?(?:\s?(?:k|m|b|bn|mn|cr|crore|lakh|million|billion|trillion))?',
    caseSensitive: false,
  );
  static final RegExp _percentPattern = RegExp(r'\b\d+(?:\.\d+)?\s?%');
  static final RegExp _marketSizePattern = RegExp(
    r'\b\d+(?:\.\d+)?\s?(?:million|billion|trillion|crore|lakh)\s+(?:users|customers|market|tam|sam|som|dollars|rupees)\b',
    caseSensitive: false,
  );

  /// Extracts a JSON object from raw model text (handles markdown code fences
  /// and surrounding prose from smaller on-device models).
  static Map<String, dynamic>? extractJsonObject(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return null;

    final fenceMatch = _jsonFencePattern.firstMatch(trimmed);
    final candidate = fenceMatch != null
        ? fenceMatch.group(1)!.trim()
        : trimmed;

    final parsed = _tryDecodeObject(candidate);
    if (parsed != null) return parsed;

    final firstBrace = candidate.indexOf('{');
    final lastBrace = candidate.lastIndexOf('}');
    if (firstBrace != -1 && lastBrace > firstBrace) {
      final sliced = _tryDecodeObject(
        candidate.substring(firstBrace, lastBrace + 1),
      );
      if (sliced != null) return sliced;
    }

    // Hybrid repair for truncated JSON from small on-device models (e.g. Qwen3 0.6B).
    if (firstBrace != -1) {
      return _tryRepairTruncatedJson(candidate.substring(firstBrace));
    }
    return null;
  }

  static Map<String, dynamic>? _tryRepairTruncatedJson(String raw) {
    // Strip trailing incomplete key/value comma and close open quotes/brackets/braces.
    var s = raw.trimRight();
    final stack = <String>[];
    var inString = false;
    var escaped = false;
    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == r'\' && inString) {
        escaped = true;
        continue;
      }
      if (ch == '"') {
        inString = !inString;
        continue;
      }
      if (inString) continue;
      if (ch == '{') {
        stack.add('}');
      } else if (ch == '[') {
        stack.add(']');
      } else if ((ch == '}' || ch == ']') &&
          stack.isNotEmpty &&
          stack.last == ch) {
        stack.removeLast();
      }
    }
    if (inString) s += '"';
    s = s.replaceAll(RegExp(r',\s*$'), '');
    // If truncated right after a colon or dangling key quote, close cleanly.
    if (RegExp(r':\s*$').hasMatch(s)) s += '""';
    final repaired = s + stack.reversed.join();
    return _tryDecodeObject(repaired);
  }

  static Map<String, dynamic>? _tryDecodeObject(String text) {
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Validates required keys exist and applies figure scrubbing, citation
  /// filtering, and Section 3 defaults.
  static List<String> sanitizeStageOutput({
    required String stageId,
    required Map<String, dynamic> data,
    required String userInputText,
    required List<String> allowedReferences,
    required List<String> requiredKeys,
  }) {
    final warnings = <String>[];

    for (final key in requiredKeys) {
      if (!data.containsKey(key)) {
        warnings.add('Missing required field "$key".');
      }
    }

    // 1. Scrub unsupported money, percentage, and market-size figures.
    int scrubbedCount = 0;
    void scrubRecursive(dynamic node, void Function(dynamic) assign) {
      if (node is String) {
        final cleaned = _scrubUnsupportedFigures(
          node,
          userInputText: userInputText,
          onScrubbed: () => scrubbedCount += 1,
        );
        assign(cleaned);
      } else if (node is List) {
        for (var i = 0; i < node.length; i++) {
          scrubRecursive(node[i], (v) => node[i] = v);
        }
      } else if (node is Map<String, dynamic>) {
        for (final key in node.keys.toList()) {
          scrubRecursive(node[key], (v) => node[key] = v);
        }
      }
    }

    scrubRecursive(data, (_) {});
    if (scrubbedCount > 0) {
      warnings.add(
        'Removed $scrubbedCount unsupported money, percentage, or market-size figure(s).',
      );
    }

    // 2. Model can never invent citations; keep only allowed retrieved/user records.
    if (stageId == 'literature') {
      if (data['closest_papers'] is List) {
        final allowedLower = allowedReferences
            .map((e) => e.trim().toLowerCase())
            .toSet();
        final rawPapers = data['closest_papers'] as List;
        final kept = rawPapers.where((item) {
          final text = item.toString().toLowerCase();
          return allowedLower.isNotEmpty &&
              allowedLower.any((ref) => ref.length >= 6 && text.contains(ref));
        }).toList();
        if (kept.length != rawPapers.length) {
          warnings.add(
            'Removed ${rawPapers.length - kept.length} unverified citation(s) not backed by retrieved records.',
          );
        }
        data['closest_papers'] = kept;
      }
      if (data['closest'] is List) {
        final maxRef = allowedReferences.length;
        final rawClosest = data['closest'] as List;
        final keptClosest = rawClosest.where((entry) {
          if (entry is! Map) return false;
          final ref = int.tryParse((entry['ref'] ?? '').toString());
          return ref != null && ref >= 1 && (maxRef == 0 || ref <= maxRef);
        }).toList();
        if (keptClosest.length != rawClosest.length) {
          warnings.add(
            'Removed ${rawClosest.length - keptClosest.length} out-of-range paper reference(s).',
          );
        }
        data['closest'] = keptClosest;
      }
    }

    // 3. Section 3 items default to "unclear" when missing or invalid.
    if (stageId == 'risks') {
      final existing = <String, Map<String, dynamic>>{};
      final rawList = data['section3'] ?? data['section_3_checklist'];
      if (rawList is List) {
        for (final entry in rawList) {
          if (entry is Map) {
            final clause = (entry['id'] ?? entry['clause'] ?? '')
                .toString()
                .trim();
            final statusRaw = (entry['flag'] ?? entry['status'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
            final status =
                const {'unlikely', 'possible', 'unclear'}.contains(statusRaw)
                ? statusRaw
                : 'unclear';
            existing[clause] = {
              'id': clause,
              'clause': clause,
              'flag': status,
              'status': status,
              'why':
                  (entry['why'] ??
                          entry['reason'] ??
                          'Not assessed — verify against the Act.')
                      .toString(),
              'reason':
                  (entry['why'] ??
                          entry['reason'] ??
                          'Not assessed — verify against the Act.')
                      .toString(),
            };
          }
        }
      }
      final normalized = <Map<String, dynamic>>[];
      var defaulted = 0;
      for (final item in kSection3Clauses) {
        final match = existing[item.clause];
        if (match != null) {
          normalized.add({
            'id': item.clause,
            'clause': item.clause,
            'label': item.label,
            'flag': match['flag'],
            'status': match['status'],
            'why': match['why'],
            'reason': match['reason'],
          });
        } else {
          defaulted += 1;
          normalized.add({
            'id': item.clause,
            'clause': item.clause,
            'label': item.label,
            'flag': 'unclear',
            'status': 'unclear',
            'why': 'Not assessed — defaulted to unclear.',
            'reason': 'Not assessed — defaulted to unclear.',
          });
        }
      }
      if (defaulted > 0) {
        warnings.add(
          'Defaulted $defaulted unassessed Section 3 item(s) to "unclear".',
        );
      }
      data['section3'] = normalized;
    }

    // 4. Always stamp disclaimer.
    data['disclaimer'] = kMandatoryDisclaimer;
    return warnings;
  }

  static String _scrubUnsupportedFigures(
    String text, {
    required String userInputText,
    required void Function() onScrubbed,
  }) {
    final userLower = userInputText.toLowerCase();
    String replaceIfUnsupported(Match m) {
      final token = m.group(0)!;
      if (userLower.contains(token.toLowerCase())) {
        return token;
      }
      onScrubbed();
      return '[figure removed — not in input]';
    }

    return text
        .replaceAllMapped(_moneyPattern, replaceIfUnsupported)
        .replaceAllMapped(_percentPattern, replaceIfUnsupported)
        .replaceAllMapped(_marketSizePattern, replaceIfUnsupported);
  }

  /// Runs an [LlmEngine] call with JSON validation and a single automatic retry.
  static Future<GuardrailResult> runValidatedStage({
    required LlmEngine engine,
    required LlmRequest request,
    required List<String> requiredKeys,
    required String userInputText,
    List<String> allowedReferences = const [],
  }) async {
    var retried = false;
    LlmResponse response = await engine.generate(request);
    Map<String, dynamic>? parsed = extractJsonObject(response.rawText);

    if (parsed == null || !_hasRequiredKeys(parsed, requiredKeys)) {
      retried = true;
      final retryRequest = LlmRequest(
        stageId: request.stageId,
        systemPrompt:
            '${request.systemPrompt}\nIMPORTANT: Previous reply was invalid JSON or missed required keys (${requiredKeys.join(', ')}). Output strictly one valid JSON object only.',
        userDataPrompt: request.userDataPrompt,
        maxOutputTokens: request.maxOutputTokens,
        temperature: 0.1,
      );
      response = await engine.generate(retryRequest);
      parsed = extractJsonObject(response.rawText);
    }

    if (parsed == null) {
      throw const FormatException(
        'Model did not return valid JSON after 1 retry. Stage marked failed.',
      );
    }

    final warnings = sanitizeStageOutput(
      stageId: request.stageId,
      data: parsed,
      userInputText: userInputText,
      allowedReferences: allowedReferences,
      requiredKeys: requiredKeys,
    );

    return GuardrailResult(
      data: parsed,
      warnings: warnings,
      retried: retried,
      metrics: response.metrics,
    );
  }

  static bool _hasRequiredKeys(
    Map<String, dynamic> data,
    List<String> requiredKeys,
  ) => requiredKeys.every(data.containsKey);

  /// Chunks long documents so smaller on-device context windows never overflow.
  static List<String> chunkDocument(String text, {int maxChunkChars = 2500}) {
    final cleaned = text.trim();
    if (cleaned.length <= maxChunkChars) {
      return cleaned.isEmpty ? [] : [cleaned];
    }

    final chunks = <String>[];
    var start = 0;
    while (start < cleaned.length) {
      var end = start + maxChunkChars;
      if (end >= cleaned.length) {
        chunks.add(cleaned.substring(start).trim());
        break;
      }
      final breakAt = cleaned.lastIndexOf('\n', end);
      if (breakAt > start + (maxChunkChars ~/ 2)) {
        end = breakAt;
      }
      chunks.add(cleaned.substring(start, end).trim());
      start = end;
    }
    return chunks.where((c) => c.isNotEmpty).toList();
  }

  /// Deterministic patent-search URLs built locally from keywords (never model-generated).
  static Map<String, String> buildPatentSearchLinks(List<String> keywords) {
    final q = keywords
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .take(5)
        .join(' ');
    final encoded = Uri.encodeQueryComponent(q);
    return {
      'Google Patents': 'https://patents.google.com/?q=$encoded',
      'The Lens': 'https://www.lens.org/lens/search/patent/list?q=$encoded',
      'Espacenet': 'https://worldwide.espacenet.com/patent/search?q=$encoded',
      'Indian Patent Search': 'https://iprsearch.ipindia.gov.in/PublicSearch/PublicationSearch/Index',
    };
  }

  static final RegExp _overconfidentPattern = RegExp(
    r'\b(100%\s+novel|definitely\s+patentable|guaranteed\s+patent|is\s+patentable|is\s+novel|first\s+of\s+its\s+kind|no\s+prior\s+art\s+exists|completely\s+unique|non-infringing)\b',
    caseSensitive: false,
  );

  /// Deterministic scan for overconfident legal/novelty wording across upstream outputs.
  static List<String> scanOverconfidentPhrases(Map<String, dynamic> upstream) {
    final found = <String>{};
    void visit(dynamic node) {
      if (node is String) {
        for (final m in _overconfidentPattern.allMatches(node)) {
          found.add(m.group(0)!);
        }
      } else if (node is List) {
        for (final item in node) {
          visit(item);
        }
      } else if (node is Map) {
        for (final val in node.values) {
          visit(val);
        }
      }
    }

    visit(upstream);
    return found.toList();
  }

  /// Deterministic fallback Section 3 checklist when a small on-device model fails
  /// to emit valid JSON on Stage 6 (`risks`).
  static Map<String, dynamic> buildDeterministicRisksFallback({
    required String kind,
    required String alreadyPublic,
  }) {
    final section3 = <Map<String, dynamic>>[];
    for (final item in kSection3Clauses) {
      var flag = 'unclear';
      var why =
          'Needs manual review against India\'s Patents Act, 1970 with an IP expert.';
      if (kind == 'software_ai' && item.clause == '3(k)') {
        flag = 'possible';
        why = 'Software/AI ideas may face Section 3(k) scrutiny; highlight concrete technical effect on hardware or system performance.';
      } else if (kind == 'bio_chem_materials' &&
          (item.clause == '3(d)' ||
              item.clause == '3(e)' ||
              item.clause == '3(j)' ||
              item.clause == '3(p)')) {
        flag = 'possible';
        why = 'Bio/chemistry/materials ideas should check efficacy data, synergy, biological source, and traditional knowledge overlap.';
      } else if (kind == 'device' && item.clause == '3(f)') {
        flag = 'possible';
        why = 'Check whether components interact in a new way rather than merely working independently.';
      }
      section3.add({
        'id': item.clause,
        'clause': item.clause,
        'label': item.label,
        'flag': flag,
        'status': flag,
        'why': why,
        'reason': why,
      });
    }

    final ethics = <String>[
      if (alreadyPublic != 'no')
        'Public disclosure risk noted (status: $alreadyPublic). Document exact dates before sharing further.',
      'Confirm safety, ethics, or regulatory approvals applicable to your domain.',
    ];

    return {
      'section3': section3,
      'technical_risks': [
        {
          'risk': 'Baseline performance evidence not yet verified locally.',
          'mitigation': 'Document test setup, conditions, and comparison against an existing method.',
        },
      ],
      'weak_points': [
        {
          'point': 'On-device model could not emit complete JSON for this stage; deterministic rule triage was applied.',
          'fix': 'Re-run Stage 6 after adding more technical detail, or review flagged clauses with an IP mentor.',
        },
      ],
      'ethical_regulatory': ethics,
      'freedom_to_operate': [
        'Check existing granted patents and commercial products in the same technical class before launch.',
      ],
      'disclaimer': kMandatoryDisclaimer,
    };
  }

  /// Deterministic fallback Stage 7 (`review`) audit computed in pure Dart.
  static Map<String, dynamic> buildDeterministicReviewFallback({
    required List<String> overconfidentPhrases,
    required List<String> missingInfo,
    required List<String> failedStages,
    required int verifiedPaperCount,
    required int totalPaperCount,
  }) {
    final issues = <Map<String, String>>[];
    if (failedStages.isNotEmpty) {
      issues.add({
        'stage': failedStages.join(', '),
        'issue': 'Some pipeline stages needed deterministic fallback because model output was incomplete.',
        'severity': 'medium',
        'fix': 'Tap retry on those stages or add shorter, more specific technical answers.',
      });
    }
    if (overconfidentPhrases.isNotEmpty) {
      issues.add({
        'stage': 'report',
        'issue':
            'Overconfident phrasing detected: ${overconfidentPhrases.take(4).join(', ')}.',
        'severity': 'high',
        'fix':
            'Replace with hedged wording ("may", "could", "worth checking").',
      });
    }
    if (totalPaperCount > 0 && verifiedPaperCount < totalPaperCount) {
      issues.add({
        'stage': 'literature',
        'issue':
            '${totalPaperCount - verifiedPaperCount} of $totalPaperCount paper(s) are not yet Crossref DOI-verified.',
        'severity': 'low',
        'fix': 'Enable Search mode to verify DOIs before citing in a formal intake.',
      });
    }

    final confidence = missingInfo.length >= 3 || failedStages.length >= 2
        ? 'low'
        : (missingInfo.isEmpty && failedStages.isEmpty && verifiedPaperCount > 0
              ? 'medium'
              : 'low');

    return {
      'issues': issues,
      'overconfident_phrases': overconfidentPhrases,
      'missing_info': missingInfo,
      'overall_confidence': confidence,
      'confidence_reason':
          'Computed deterministically from intake completeness, DOI verification ($verifiedPaperCount/$totalPaperCount), and stage health.',
      'disclaimer': kMandatoryDisclaimer,
    };
  }

  /// Deterministic IP Filing-Readiness Score (0–100) for students and IP clinics.
  static ({int score, String band, List<String> gaps}) computeFilingReadiness({
    required bool hasTitle,
    required bool hasProblem,
    required bool hasSolution,
    required bool hasFollowUps,
    required String alreadyPublic,
    required bool hasDisclosureDates,
    required bool hasApplicantInfo,
    required bool hasLiterature,
    required bool hasCompletedRisks,
    required bool hasCompletedPolish,
  }) {
    var score = 0;
    final gaps = <String>[];

    if (hasTitle && hasProblem && hasSolution) {
      score += 25;
    } else {
      gaps.add('Complete title, problem, and solution.');
    }
    if (hasFollowUps) {
      score += 15;
    } else {
      gaps.add('Answer the targeted follow-up questions.');
    }
    if (hasLiterature) {
      score += 15;
    } else {
      gaps.add('Attach at least one real OpenAlex/known prior-art source.');
    }
    if (hasCompletedRisks) {
      score += 15;
    } else {
      gaps.add('Review the Section 3 risk checklist.');
    }
    if (hasCompletedPolish) {
      score += 15;
    } else {
      gaps.add('Complete the polished intake sheet.');
    }
    if (alreadyPublic == 'no' || hasDisclosureDates) {
      score += 10;
    } else {
      gaps.add('Record exact dates for any public disclosure.');
    }
    if (hasApplicantInfo) {
      score += 5;
    } else {
      gaps.add('Add applicant/supervisor & co-inventor details.');
    }

    final band = score >= 80
        ? 'Ready for IP mentor review'
        : score >= 55
        ? 'Good draft — close key gaps'
        : 'Early stage — build details';
    return (score: score, band: band, gaps: gaps);
  }
}
