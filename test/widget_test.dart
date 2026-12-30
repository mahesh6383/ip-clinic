import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/app/app_controller.dart';
import 'package:ip_clinic/core/egress/egress_gate.dart';
import 'package:ip_clinic/core/storage/app_store.dart';
import 'package:ip_clinic/main.dart';
import 'package:ip_clinic/features/quick_check/quick_check_screen.dart';

void main() {
  testWidgets('onboarding and immediate local quick check work', (
    tester,
  ) async {
    final store = AppStore.inMemory();
    final gate = EgressGate(initialMode: PrivacyMode.localOnly);
    final controller = AppController(store: store, egressGate: gate);
    await controller.initialize(checkDiskModel: false);
    expect(controller.section3Config, isNotNull);

    await tester.pumpWidget(IpClinicApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('IP Clinic'), findsOneWidget);
    expect(find.text('Choose your local AI model'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Workspace'));
    await tester.pumpAndSettle();

    expect(find.text('Idea'), findsOneWidget);
    expect(find.text('Quick check'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Academy'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);

    // Run deterministic screening without calling the model pipeline.
    await tester.tap(find.text('Quick check'));
    await tester.pumpAndSettle();

    expect(find.byType(QuickCheckScreen), findsOneWidget);
    await tester.ensureVisible(find.text('Run quick check'));
    await tester.tap(find.text('Run quick check'));
    await tester.pumpAndSettle();
    expect(controller.quickCheckResult, isNotNull);
    await tester.scrollUntilVisible(find.text('Section 3 screening'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('Section 3 screening'), findsOneWidget);
    expect(find.text('File completeness'), findsOneWidget);
    expect(find.byIcon(Icons.shield_outlined), findsWidgets);
  });
}
