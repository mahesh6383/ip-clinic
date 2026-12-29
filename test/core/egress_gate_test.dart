import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/core/egress/egress_gate.dart';

class _SpyTransport implements EgressTransport {
  int sendCount = 0;

  @override
  Future<EgressResponse> send(EgressRequest request) async {
    sendCount += 1;
    return const EgressResponse(statusCode: 200, body: '{}');
  }
}

void main() {
  test(
    'Local only mode blocks all search, DOI, and cloud assist requests',
    () async {
      final spy = _SpyTransport();
      final gate = EgressGate(
        initialMode: PrivacyMode.localOnly,
        transport: spy,
      );

      for (final purpose in [
        EgressPurpose.keywordSearch,
        EgressPurpose.doiLookup,
        EgressPurpose.cloudAssist,
      ]) {
        await expectLater(
          gate.send(
            EgressRequest(
              method: 'GET',
              uri: Uri.parse('https://example.org/api'),
              purpose: purpose,
              userConfirmed: true,
            ),
          ),
          throwsA(isA<EgressBlockedException>()),
        );
      }

      expect(spy.sendCount, 0);
      expect(gate.log.length, 3);
      expect(gate.log.every((e) => !e.allowed), isTrue);
    },
  );

  test('One-time model download requires explicit user confirmation', () async {
    final spy = _SpyTransport();
    final gate = EgressGate(initialMode: PrivacyMode.localOnly, transport: spy);

    await expectLater(
      gate.send(
        EgressRequest(
          method: 'GET',
          uri: Uri.parse('https://huggingface.co/example.litertlm'),
          purpose: EgressPurpose.modelDownload,
          userConfirmed: false,
        ),
      ),
      throwsA(isA<EgressBlockedException>()),
    );
    expect(spy.sendCount, 0);

    await gate.send(
      EgressRequest(
        method: 'GET',
        uri: Uri.parse('https://huggingface.co/example.litertlm'),
        purpose: EgressPurpose.modelDownload,
        userConfirmed: true,
      ),
    );
    expect(spy.sendCount, 1);
  });

  test('Search mode allows only short confirmed keywords/DOIs', () async {
    final spy = _SpyTransport();
    final gate = EgressGate(initialMode: PrivacyMode.search, transport: spy);

    await expectLater(
      gate.send(
        EgressRequest(
          method: 'GET',
          uri: Uri.parse('https://api.openalex.org/works?search=solar'),
          purpose: EgressPurpose.keywordSearch,
          payloadPreview: 'solar grain',
          userConfirmed: false,
        ),
      ),
      throwsA(isA<EgressBlockedException>()),
    );

    await expectLater(
      gate.send(
        EgressRequest(
          method: 'GET',
          uri: Uri.parse('https://api.openalex.org/works'),
          purpose: EgressPurpose.keywordSearch,
          payloadPreview: 'x' * 501,
          userConfirmed: true,
        ),
      ),
      throwsA(isA<EgressBlockedException>()),
    );

    await expectLater(
      gate.send(
        EgressRequest(
          method: 'GET',
          uri: Uri.parse('https://unapproved.example/search?search=solar'),
          purpose: EgressPurpose.keywordSearch,
          payloadPreview: 'solar',
          userConfirmed: true,
        ),
      ),
      throwsA(isA<EgressBlockedException>()),
    );

    await gate.send(
      EgressRequest(
        method: 'GET',
        uri: Uri.parse('https://api.openalex.org/works?search=solar%20grain'),
        purpose: EgressPurpose.keywordSearch,
        payloadPreview: 'solar grain',
        userConfirmed: true,
      ),
    );
    expect(spy.sendCount, 1);

    await expectLater(
      gate.send(
        EgressRequest(
          method: 'GET',
          uri: Uri.parse(
            'https://api.openalex.org/works?search=solar%20grain%20private%20idea',
          ),
          purpose: EgressPurpose.keywordSearch,
          payloadPreview: 'solar grain',
          userConfirmed: true,
        ),
      ),
      throwsA(isA<EgressBlockedException>()),
    );

    await expectLater(
      gate.send(
        EgressRequest(
          method: 'GET',
          uri: Uri.parse('https://api.openalex.org/works/not-a-doi'),
          purpose: EgressPurpose.doiLookup,
          payloadPreview: 'private idea details',
          userConfirmed: true,
        ),
      ),
      throwsA(isA<EgressBlockedException>()),
    );

    await gate.send(
      EgressRequest(
        method: 'GET',
        uri: Uri.parse('https://api.crossref.org/works/10.1000%2Fexample'),
        purpose: EgressPurpose.doiLookup,
        payloadPreview: '10.1000/example',
        userConfirmed: true,
      ),
    );
    expect(spy.sendCount, 2);
  });

  test('Cloud assist requires per-request confirmation', () async {
    final spy = _SpyTransport();
    final gate = EgressGate(
      initialMode: PrivacyMode.cloudAssist,
      transport: spy,
    );

    await expectLater(
      gate.send(
        EgressRequest(
          method: 'POST',
          uri: Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
          purpose: EgressPurpose.cloudAssist,
          payloadPreview: 'exact text',
          userConfirmed: false,
        ),
      ),
      throwsA(isA<EgressBlockedException>()),
    );
    expect(spy.sendCount, 0);

    await gate.send(
      EgressRequest(
        method: 'POST',
        uri: Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        purpose: EgressPurpose.cloudAssist,
        payloadPreview: 'exact text',
        userConfirmed: true,
      ),
    );
    expect(spy.sendCount, 1);
  });
}
