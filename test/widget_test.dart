import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/app/app_controller.dart';
import 'package:ip_clinic/core/egress/egress_gate.dart';
import 'package:ip_clinic/core/storage/app_store.dart';
import 'package:ip_clinic/main.dart';

void main() {
  testWidgets('renders IP Clinic shell with persistent Local only badge',
      (tester) async {
    final store = AppStore.inMemory();
    final gate = EgressGate(initialMode: PrivacyMode.localOnly);
    final controller = AppController(store: store, egressGate: gate);
    await controller.initialize();

    await tester.pumpWidget(IpClinicApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('IP Clinic'), findsOneWidget);
    expect(find.text('Local only'), findsOneWidget);
    expect(find.text('Intake'), findsOneWidget);
    expect(find.text('Analyze'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Academy'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Analyze'));
    await tester.pumpAndSettle();
    expect(find.text('Run all 8 stages'), findsOneWidget);
    expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
  });
}
