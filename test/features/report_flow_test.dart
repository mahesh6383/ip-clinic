import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ip_clinic/app/app_controller.dart';
import 'package:ip_clinic/core/egress/egress_gate.dart';
import 'package:ip_clinic/core/storage/app_store.dart';
import 'package:ip_clinic/features/report/report_screen.dart';

void main() {
  testWidgets('Brief keeps stage order and Intake holds the file checklist', (
    tester,
  ) async {
    final controller = AppController(
      store: AppStore.inMemory(),
      egressGate: EgressGate(initialMode: PrivacyMode.localOnly),
    );
    await controller.initialize(checkDiskModel: false);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportScreen(
            controller: controller,
            onOpenIdea: () {},
            onOpenComparison: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1. Overview'), findsOneWidget);
    expect(find.text('2. Literature review'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -650));
    await tester.pumpAndSettle();
    expect(find.text('3. Prior-art search plan'), findsOneWidget);
    expect(find.text('Filing file checklist'), findsNothing);

    await tester.tap(find.text('Intake'));
    await tester.pumpAndSettle();
    expect(find.text('Filing file checklist'), findsOneWidget);
    expect(find.text('Problem and solution'), findsOneWidget);
  });
}
