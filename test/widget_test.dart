import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/app/app_controller.dart';
import 'package:ip_clinic/core/egress/egress_gate.dart';
import 'package:ip_clinic/core/storage/app_store.dart';
import 'package:ip_clinic/main.dart';

void main() {
  testWidgets('onboarding, automated pipeline pause/resume, and tabs work',
      (tester) async {
    final store = AppStore.inMemory();
    final gate = EgressGate(initialMode: PrivacyMode.localOnly);
    final controller = AppController(store: store, egressGate: gate);
    await controller.initialize(checkDiskModel: false);

    await tester.pumpWidget(IpClinicApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('IP Clinic'), findsOneWidget);
    expect(find.text('Choose your local AI model'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Workspace'));
    await tester.pumpAndSettle();

    expect(find.text('Idea'), findsOneWidget);
    expect(find.text('Pipeline'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Academy'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);

    // Go to Pipeline and start automated run (pauses for progressive follow-ups!)
    await tester.tap(find.text('Pipeline'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start analysis'));
    await tester.pumpAndSettle();

    expect(find.text('Submit & Continue Steps 2–8'), findsOneWidget);
    expect(find.byIcon(Icons.shield_outlined), findsWidgets);
  });
}
