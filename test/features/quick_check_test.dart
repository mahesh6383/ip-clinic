import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/features/checklist/filing_checklist.dart';
import 'package:ip_clinic/features/intake/idea_models.dart';
import 'package:ip_clinic/features/quick_check/quick_check.dart';
import 'package:ip_clinic/app/app_controller.dart';
import 'package:ip_clinic/core/egress/egress_gate.dart';
import 'package:ip_clinic/core/llm/fake_llm_engine.dart';
import 'package:ip_clinic/core/llm/model_manifest.dart';
import 'package:ip_clinic/core/storage/app_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Section 3 screen marks matching signals possible and other clauses unclear', () async {
    final text = await rootBundle.loadString('assets/config/section3_screening_v1.json');
    final config = Section3Config.fromText(text);
    final idea = IdeaInput(workingTitle: 'Offline algorithm tool', problem: 'A business method needs help', solution: 'Software program uses an algorithm');
    final result = const QuickCheckOrchestrator().run(
      idea: idea,
      checklist: FilingChecklist.evaluate(idea: idea, retrievedPapers: const []),
      config: config,
    );

    expect(result.reviewed, isFalse);
    expect(result.section3, hasLength(12));
    expect(result.section3.firstWhere((row) => row.clause.id == '3(k)').flag, Section3Flag.possible);
    expect(result.section3.firstWhere((row) => row.clause.id == '3(i)').flag, Section3Flag.unclear);
    expect(result.section3.firstWhere((row) => row.clause.id == '3(i)').reason, contains('remains unclear'));
  });

  test('public disclosure state adds a warning flag', () async {
    final text = await rootBundle.loadString('assets/config/section3_screening_v1.json');
    final result = const QuickCheckOrchestrator().run(
      idea: IdeaInput(alreadyPublic: 'partly'),
      checklist: FilingChecklist.evaluate(idea: IdeaInput(), retrievedPapers: const []),
      config: Section3Config.fromText(text),
    );
    expect(result.publicDisclosureWarning, isTrue);
  });

  test('optional assist streams once and invalid output leaves local result intact', () async {
    var calls = 0;
    final engine = FakeLlmEngine(rawOverride: (request, _) {
      calls++;
      return '{"summary":"A short draft.","missing_info":["Add evidence."]}';
    });
    final controller = AppController(store: AppStore.inMemory(), egressGate: EgressGate(initialMode: PrivacyMode.localOnly), llmEngine: engine);
    await controller.initialize(checkDiskModel: false);
    await engine.loadModel(spec: ModelCatalog.qwen306bFull, localFilePath: 'preview');
    controller.runQuickCheck();
    await controller.runQuickAssist();
    await controller.runQuickAssist();
    expect(calls, 1);
    expect(controller.quickCheckResult, isNotNull);
    expect(controller.quickAssistText, contains('A short draft.'));
    expect(controller.quickAssistStatus, contains('Short local AI draft'));
  });
}
