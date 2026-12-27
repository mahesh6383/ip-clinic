import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/app/app_controller.dart';
import 'package:ip_clinic/core/egress/egress_gate.dart';
import 'package:ip_clinic/core/storage/app_store.dart';
import 'package:ip_clinic/main.dart';

void main() {
  testWidgets('onboarding shows one-tap model setup and enters workspace',
      (tester) async {
    final store = AppStore.inMemory();
    final gate = EgressGate(initialMode: PrivacyMode.localOnly);
    final controller = AppController(store: store, egressGate: gate);
    await controller.initialize(checkDiskModel: false);

    await tester.pumpWidget(IpClinicApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('IP Clinic'), findsOneWidget);
    expect(find.text('Choose your local AI model'), findsOneWidget);
    expect(find.textContaining('Qwen3 0.6B'), findsWidgets);
    expect(find.textContaining('Gemma 4 E2B'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Workspace'));
    await tester.pumpAndSettle();

    expect(find.text('Local only'), findsOneWidget);
    expect(find.text('Idea'), findsOneWidget);
    expect(find.text('Build'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Academy'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);

    await tester.tap(find.text('Build'));
    await tester.pumpAndSettle();
    expect(find.text('Run full pipeline'), findsOneWidget);
    expect(find.text('Fetch real papers'), findsOneWidget);
    expect(find.byIcon(Icons.shield_outlined), findsWidgets);
  });
}
