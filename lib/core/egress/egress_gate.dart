import 'dart:convert';
import 'dart:io';

/// The three privacy modes, always visible in the UI.
enum PrivacyMode {
  localOnly(
    label: 'Local only',
    shortLabel: 'Local',
    description: 'No network requests at all. Everything stays on this device.',
  ),
  search(
    label: 'Search',
    shortLabel: 'Search',
    description: 'Only short keywords and DOIs leave the device, shown for editing before first send.',
  ),
  cloudAssist(
    label: 'Cloud assist',
    shortLabel: 'Cloud',
    description: 'Opt-in per request. Exact text and provider are shown and require confirmation.',
  );

  const PrivacyMode({
    required this.label,
    required this.shortLabel,
    required this.description,
  });

  final String label;
  final String shortLabel;
  final String description;
}

/// Purpose classification for every outbound network request.
enum EgressPurpose {
  modelDownload,
  signedPublicConfig,
  keywordSearch,
  doiLookup,
  cloudAssist,
}

/// A readable audit entry recorded by [EgressGate].
class EgressLogEntry {
  const EgressLogEntry({
    required this.id,
    required this.timestamp,
    required this.mode,
    required this.purpose,
    required this.uri,
    required this.payloadPreview,
    required this.allowed,
    required this.reason,
  });

  final String id;
  final DateTime timestamp;
  final PrivacyMode mode;
  final EgressPurpose purpose;
  final String uri;
  final String payloadPreview;
  final bool allowed;
  final String reason;

  Map<String, dynamic> toJson() => {
    'id': id,
    'timestamp': timestamp.toIso8601String(),
    'mode': mode.name,
    'purpose': purpose.name,
    'uri': uri,
    'payloadPreview': payloadPreview,
    'allowed': allowed,
    'reason': reason,
  };

  factory EgressLogEntry.fromJson(Map<String, dynamic> json) => EgressLogEntry(
    id: json['id'] as String? ?? '',
    timestamp:
        DateTime.tryParse(json['timestamp'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    mode: PrivacyMode.values.firstWhere(
      (m) => m.name == json['mode'],
      orElse: () => PrivacyMode.localOnly,
    ),
    purpose: EgressPurpose.values.firstWhere(
      (p) => p.name == json['purpose'],
      orElse: () => EgressPurpose.keywordSearch,
    ),
    uri: json['uri'] as String? ?? '',
    payloadPreview: json['payloadPreview'] as String? ?? '',
    allowed: json['allowed'] as bool? ?? false,
    reason: json['reason'] as String? ?? '',
  );
}

/// Typed outbound request routed strictly through [EgressGate].
class EgressRequest {
  const EgressRequest({
    required this.method,
    required this.uri,
    required this.purpose,
    this.headers = const {},
    this.body,
    this.payloadPreview = '',
    this.userConfirmed = false,
  });

  final String method;
  final Uri uri;
  final EgressPurpose purpose;
  final Map<String, String> headers;
  final String? body;
  final String payloadPreview;
  final bool userConfirmed;
}

class EgressResponse {
  const EgressResponse({
    required this.statusCode,
    required this.body,
    this.headers = const {},
  });

  final int statusCode;
  final String body;
  final Map<String, String> headers;
}

class EgressBlockedException implements Exception {
  const EgressBlockedException(this.reason);
  final String reason;

  @override
  String toString() => 'EgressBlockedException: $reason';
}

/// Transport seam so unit tests can verify zero calls are made in Local only.
abstract interface class EgressTransport {
  Future<EgressResponse> send(EgressRequest request);
}

class IoHttpEgressTransport implements EgressTransport {
  @override
  Future<EgressResponse> send(EgressRequest request) async {
    final client = HttpClient();
    try {
      final ioReq = await client.openUrl(request.method, request.uri);
      request.headers.forEach(ioReq.headers.set);
      if (request.body != null) {
        ioReq.write(request.body);
      }
      final ioRes = await ioReq.close();
      final body = await ioRes.transform(utf8.decoder).join();
      final headers = <String, String>{};
      ioRes.headers.forEach((name, values) {
        headers[name] = values.join(', ');
      });
      return EgressResponse(
        statusCode: ioRes.statusCode,
        body: body,
        headers: headers,
      );
    } finally {
      client.close();
    }
  }
}

/// The single module permitted to open network connections.
///
/// Enforces [PrivacyMode] rules strictly and maintains an inspectable log.
class EgressGate {
  EgressGate({
    PrivacyMode initialMode = PrivacyMode.localOnly,
    EgressTransport? transport,
    List<EgressLogEntry>? initialLog,
    this.onLogChanged,
  }) : mode = initialMode,
       _transport = transport ?? IoHttpEgressTransport(),
       _log = List<EgressLogEntry>.from(initialLog ?? const []);

  PrivacyMode mode;
  final EgressTransport _transport;
  final List<EgressLogEntry> _log;
  final void Function(List<EgressLogEntry> log)? onLogChanged;
  int _counter = 0;

  List<EgressLogEntry> get log => List.unmodifiable(_log);

  void clearLog() {
    _log.clear();
    onLogChanged?.call(log);
  }

  Future<EgressResponse> send(EgressRequest request) async {
    final blockReason = _evaluateBlockReason(request);
    if (blockReason != null) {
      _record(request, allowed: false, reason: blockReason);
      throw EgressBlockedException(blockReason);
    }
    _record(request, allowed: true, reason: 'Permitted under ${mode.label}');
    return _transport.send(request);
  }

  /// Streams a large user-confirmed model download directly to [targetFile]
  /// with HTTP Range resume support. Still enforced and logged by [EgressGate].
  Future<int> downloadToFile({
    required EgressRequest request,
    required File targetFile,
    required int expectedTotalBytes,
    required void Function(int receivedBytes, int totalBytes) onProgress,
    bool Function()? isCancelled,
  }) async {
    final blockReason = _evaluateBlockReason(request);
    if (blockReason != null) {
      _record(request, allowed: false, reason: blockReason);
      throw EgressBlockedException(blockReason);
    }

    await targetFile.parent.create(recursive: true);
    var existingBytes = await targetFile.exists()
        ? await targetFile.length()
        : 0;
    if (expectedTotalBytes > 0 && existingBytes > expectedTotalBytes) {
      await targetFile.delete();
      existingBytes = 0;
    }

    _record(
      request,
      allowed: true,
      reason: existingBytes > 0
          ? 'Resuming confirmed download from $existingBytes bytes'
          : 'Starting confirmed download',
    );

    final client = HttpClient()..autoUncompress = false;
    IOSink? sink;
    try {
      final ioReq = await client.openUrl('GET', request.uri);
      ioReq.followRedirects = true;
      ioReq.maxRedirects = 8;
      request.headers.forEach(ioReq.headers.set);
      if (existingBytes > 0) {
        ioReq.headers.set('Range', 'bytes=$existingBytes-');
      }

      final ioRes = await ioReq.close();
      if (ioRes.statusCode == 401 || ioRes.statusCode == 403) {
        throw HttpException(
          'Access denied (HTTP ${ioRes.statusCode}). This repository may require accepting the license on Hugging Face and providing a free read-only token.',
          uri: request.uri,
        );
      }
      if (ioRes.statusCode == 416) {
        // Range already satisfied — assume file complete.
        onProgress(
          existingBytes,
          expectedTotalBytes > 0 ? expectedTotalBytes : existingBytes,
        );
        return ioRes.statusCode;
      }
      if (ioRes.statusCode != 200 && ioRes.statusCode != 206) {
        throw HttpException(
          'Download failed with HTTP ${ioRes.statusCode}.',
          uri: request.uri,
        );
      }

      final isResume = ioRes.statusCode == 206 && existingBytes > 0;
      if (!isResume) {
        existingBytes = 0;
      }
      final contentLen = ioRes.contentLength;
      final totalBytes = contentLen > 0
          ? existingBytes + contentLen
          : (expectedTotalBytes > 0 ? expectedTotalBytes : 0);

      sink = targetFile.openWrite(
        mode: isResume ? FileMode.append : FileMode.write,
      );
      var received = existingBytes;
      onProgress(received, totalBytes);

      await for (final chunk in ioRes) {
        if (isCancelled != null && isCancelled()) {
          throw const EgressBlockedException('Download paused by user.');
        }
        sink.add(chunk);
        received += chunk.length;
        onProgress(received, totalBytes);
      }
      await sink.flush();
      return ioRes.statusCode;
    } finally {
      await sink?.close();
      client.close();
    }
  }

  String? _evaluateBlockReason(EgressRequest request) {
    // Explicit user-confirmed one-time model or signed public config downloads
    // are the only documented exceptions allowed in Local only mode.
    if (request.purpose == EgressPurpose.modelDownload ||
        request.purpose == EgressPurpose.signedPublicConfig) {
      if (!request.userConfirmed) {
        return 'Explicit user confirmation required before downloading.';
      }
      return null;
    }

    switch (mode) {
      case PrivacyMode.localOnly:
        return 'Blocked: app is in Local only mode.';
      case PrivacyMode.search:
        if (request.purpose == EgressPurpose.keywordSearch) {
          if (!const {
            'api.openalex.org',
            'api.crossref.org',
          }.contains(request.uri.host)) {
            return 'Blocked: this search provider is not enabled.';
          }
          if (!request.userConfirmed) {
            return 'Blocked: keywords require user review before sending.';
          }
          if ((request.body ?? '').length > 500 ||
              request.payloadPreview.trim().isEmpty ||
              request.payloadPreview.length > 500) {
            return 'Blocked: Search mode allows only short keywords.';
          }
          final queryParameter = request.uri.host == 'api.openalex.org'
              ? 'search'
              : 'query.bibliographic';
          if (request.body != null ||
              request.uri.queryParameters[queryParameter] !=
                  request.payloadPreview.trim()) {
            return 'Blocked: only the reviewed keyword string may be sent.';
          }
          return null;
        }
        if (request.purpose == EgressPurpose.doiLookup) {
          if (request.uri.host != 'api.crossref.org') {
            return 'Blocked: DOI checks must use the Crossref provider.';
          }
          if (!request.userConfirmed) {
            return 'Blocked: DOI strings require user review before sending.';
          }
          if ((request.body ?? '').length > 500 ||
              request.payloadPreview.length > 500 ||
              !RegExp(r'^10\.\d{4,9}/\S+$')
                  .hasMatch(request.payloadPreview.trim())) {
            return 'Blocked: DOI lookup requires a short DOI identifier.';
          }
          final uriDoi = request.uri.pathSegments.isEmpty
              ? ''
              : Uri.decodeComponent(request.uri.pathSegments.last);
          if (request.body != null ||
              request.uri.queryParameters.isNotEmpty ||
              uriDoi.toLowerCase() !=
                  request.payloadPreview.trim().toLowerCase()) {
            return 'Blocked: only the reviewed DOI string may be sent.';
          }
          return null;
        }
        return 'Blocked: ${request.purpose.name} is not allowed in Search mode.';
      case PrivacyMode.cloudAssist:
        if (request.purpose == EgressPurpose.cloudAssist &&
            !request.userConfirmed) {
          return 'Blocked: Cloud assist requires per-request confirmation.';
        }
        return null;
    }
  }

  void _record(
    EgressRequest request, {
    required bool allowed,
    required String reason,
  }) {
    _counter += 1;
    _log.insert(
      0,
      EgressLogEntry(
        id: 'egress_${DateTime.now().millisecondsSinceEpoch}_$_counter',
        timestamp: DateTime.now(),
        mode: mode,
        purpose: request.purpose,
        uri: request.uri.toString(),
        payloadPreview: request.payloadPreview.length > 160
            ? '${request.payloadPreview.substring(0, 160)}...'
            : request.payloadPreview,
        allowed: allowed,
        reason: reason,
      ),
    );
    if (_log.length > 200) {
      _log.removeRange(200, _log.length);
    }
    onLogChanged?.call(log);
  }
}
