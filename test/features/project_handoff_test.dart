import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/features/handoff/project_handoff.dart';

void main() {
  test('versioned encrypted handoff round trips and authenticates password and contents', () async {
    const handoff = ProjectHandoff.testing();
    final payload = <String, dynamic>{'schemaVersion': 1, 'idea': {'title': 'Offline water sensor'}};
    final encrypted = await handoff.encrypt(payload, 'long test passphrase');
    final envelope = jsonDecode(utf8.decode(encrypted)) as Map<String, dynamic>;
    expect(envelope['format'], 'ipclinic');
    expect(envelope['version'], 1);
    expect(envelope['cipher'], 'AES-256-GCM');
    expect(await handoff.decrypt(encrypted, 'long test passphrase'), payload);
    await expectLater(handoff.decrypt(encrypted, 'wrong passphrase'), throwsA(anything));

    final changedEnvelope = Map<String, dynamic>.from(envelope);
    final ciphertext = base64Decode(envelope['ciphertext'] as String);
    ciphertext[0] ^= 1;
    changedEnvelope['ciphertext'] = base64Encode(ciphertext);
    await expectLater(handoff.decrypt(utf8.encode(jsonEncode(changedEnvelope)), 'long test passphrase'), throwsA(anything));
  });

  test('short passphrases are rejected', () async {
    await expectLater(const ProjectHandoff.testing().encrypt({'schemaVersion': 1}, 'short'), throwsArgumentError);
  });
}
