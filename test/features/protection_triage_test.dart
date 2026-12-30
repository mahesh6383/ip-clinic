import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/core/storage/app_store.dart';
import 'package:ip_clinic/features/triage/protection_triage.dart';

void main() {
  late ProtectionTriageConfig config;

  setUpAll(() async {
    config = ProtectionTriageConfig.fromText(
      await File('assets/config/protection_triage_v1.json').readAsString(),
    );
  });

  test('triage config is versioned, sourced, and visibly unreviewed', () {
    expect(config.version, 1);
    expect(config.questions, hasLength(8));
    expect(config.routes.map((route) => route.id), [
      'patent',
      'design',
      'copyright',
      'trademark',
      'trade_secret',
    ]);
    for (final question in config.questions) {
      expect(question.source, isNotEmpty, reason: question.id);
      expect(question.reviewed, isFalse, reason: question.id);
    }
    for (final route in config.routes) {
      expect(route.source, isNotEmpty, reason: route.id);
      expect(route.reviewed, isFalse, reason: route.id);
      expect(route.academyModuleId, isNotEmpty);
    }
    expect(config.disclosureWarning.reviewed, isFalse);
    expect(config.ownershipNote.reviewed, isFalse);
  });

  test(
    'patent route covers yes, no, not sure, and incomplete combinations',
    () {
      expect(
        status(config, {
          'technical_solution': 'yes',
          'technical_effect': 'yes',
        }, 'patent'),
        TriageStatus.worthChecking,
      );
      expect(
        status(config, {
          'technical_solution': 'no',
          'technical_effect': 'yes',
        }, 'patent'),
        TriageStatus.probablyNot,
      );
      expect(
        status(config, {
          'technical_solution': 'not_sure',
          'technical_effect': 'yes',
        }, 'patent'),
        TriageStatus.unclear,
      );
      expect(
        status(config, {
          'technical_solution': 'yes',
          'technical_effect': 'no',
        }, 'patent'),
        TriageStatus.unclear,
      );
      expect(status(config, {}, 'patent'), TriageStatus.unclear);
    },
  );

  test('design route covers all answer branches', () {
    expect(
      status(config, {'visual_appearance': 'yes'}, 'design'),
      TriageStatus.worthChecking,
    );
    expect(
      status(config, {'visual_appearance': 'no'}, 'design'),
      TriageStatus.probablyNot,
    );
    expect(
      status(config, {'visual_appearance': 'not_sure'}, 'design'),
      TriageStatus.unclear,
    );
    expect(status(config, {}, 'design'), TriageStatus.unclear);
  });

  test('copyright route covers all answer branches', () {
    expect(
      status(config, {'original_expression': 'yes'}, 'copyright'),
      TriageStatus.worthChecking,
    );
    expect(
      status(config, {'original_expression': 'no'}, 'copyright'),
      TriageStatus.probablyNot,
    );
    expect(
      status(config, {'original_expression': 'not_sure'}, 'copyright'),
      TriageStatus.unclear,
    );
    expect(status(config, {}, 'copyright'), TriageStatus.unclear);
  });

  test('trademark route covers all answer branches', () {
    expect(
      status(config, {'brand_sign': 'yes'}, 'trademark'),
      TriageStatus.worthChecking,
    );
    expect(
      status(config, {'brand_sign': 'no'}, 'trademark'),
      TriageStatus.probablyNot,
    );
    expect(
      status(config, {'brand_sign': 'not_sure'}, 'trademark'),
      TriageStatus.unclear,
    );
    expect(status(config, {}, 'trademark'), TriageStatus.unclear);
  });

  test('trade secret route checks confidentiality and public disclosure', () {
    expect(
      status(config, {
        'confidential_knowhow': 'yes',
        'public_disclosure': 'no',
      }, 'trade_secret'),
      TriageStatus.worthChecking,
    );
    expect(
      status(config, {
        'confidential_knowhow': 'no',
        'public_disclosure': 'no',
      }, 'trade_secret'),
      TriageStatus.probablyNot,
    );
    expect(
      status(config, {
        'confidential_knowhow': 'yes',
        'public_disclosure': 'yes',
      }, 'trade_secret'),
      TriageStatus.unclear,
    );
    expect(
      status(config, {
        'confidential_knowhow': 'yes',
        'public_disclosure': 'not_sure',
      }, 'trade_secret'),
      TriageStatus.unclear,
    );
    expect(
      status(config, {
        'confidential_knowhow': 'not_sure',
        'public_disclosure': 'no',
      }, 'trade_secret'),
      TriageStatus.unclear,
    );
    expect(status(config, {}, 'trade_secret'), TriageStatus.unclear);
  });

  test(
    'multiple routes can be worth checking and retain their answer trace',
    () {
      final answers = {
        'technical_solution': 'yes',
        'technical_effect': 'yes',
        'visual_appearance': 'yes',
        'original_expression': 'yes',
        'brand_sign': 'no',
        'confidential_knowhow': 'yes',
        'public_disclosure': 'no',
        'shared_creation': 'yes',
      };
      final triage = ProtectionTriage.evaluate(config, answers);
      final statuses = {
        for (final result in triage.results) result.routeId: result.status,
      };
      expect(statuses['patent'], TriageStatus.worthChecking);
      expect(statuses['design'], TriageStatus.worthChecking);
      expect(statuses['copyright'], TriageStatus.worthChecking);
      expect(statuses['trademark'], TriageStatus.probablyNot);
      expect(statuses['trade_secret'], TriageStatus.worthChecking);
      expect(
        triage.results
            .firstWhere((result) => result.routeId == 'patent')
            .answerTrace,
        {
          'technical_solution': 'yes',
          'technical_effect': 'yes',
          'public_disclosure': 'no',
        },
      );
    },
  );

  test('triage answer and result data round trips for resume', () {
    final original = ProtectionTriage.evaluate(config, {
      'technical_solution': 'yes',
      'technical_effect': 'not_sure',
    });
    final restored = ProtectionTriage.fromJson(original.toJson());
    expect(restored.configVersion, config.version);
    expect(restored.answers, original.answers);
    expect(restored.results.first.status, TriageStatus.unclear);
  });

  test('AppStore persists saved triage answers locally', () async {
    final store = AppStore.inMemory();
    final triage = ProtectionTriage.evaluate(config, {
      'technical_solution': 'yes',
    });
    await store.setProtectionTriage(triage.toJson());

    final restored = ProtectionTriage.fromJson(store.protectionTriage!);
    expect(restored.answers['technical_solution'], 'yes');
    expect(restored.results.first.status, TriageStatus.unclear);
  });
}

TriageStatus status(
  ProtectionTriageConfig config,
  Map<String, String> answers,
  String routeId,
) => ProtectionTriage.evaluate(
  config,
  answers,
).results.firstWhere((result) => result.routeId == routeId).status;
