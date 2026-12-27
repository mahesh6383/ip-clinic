import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../egress/egress_gate.dart';
import 'model_manifest.dart';

class ModelDownloadProgress {
  const ModelDownloadProgress({
    required this.receivedBytes,
    required this.totalBytes,
    required this.stageLabel,
  });

  final int receivedBytes;
  final int totalBytes;
  final String stageLabel;

  double? get fraction =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;

  String get formattedProgress {
    final gotMb = (receivedBytes / (1024 * 1024)).toStringAsFixed(0);
    if (totalBytes <= 0) return '$gotMb MB downloaded';
    final totMb = (totalBytes / (1024 * 1024)).toStringAsFixed(0);
    final pct = ((receivedBytes / totalBytes) * 100).clamp(0, 100).toStringAsFixed(1);
    return '$gotMb / $totMb MB ($pct%)';
  }
}

/// Manages one-tap downloading, HTTP Range resume, SHA-256 verification, and
/// sandboxed storage of `.litertlm` models.
///
/// Strictly routes every byte through [EgressGate].
class ModelDownloader {
  ModelDownloader({required this.egressGate});

  final EgressGate egressGate;

  Future<Directory> modelsDirectory() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/models');
    await dir.create(recursive: true);
    return dir;
  }

  Future<String> localPathFor(ModelSpec spec) async {
    final dir = await modelsDirectory();
    return '${dir.path}/${spec.fileName}';
  }

  Future<bool> isInstalled(ModelSpec spec) async {
    final path = await localPathFor(spec);
    final file = File(path);
    if (!await file.exists()) return false;
    final len = await file.length();
    // Guard against truncated partial files left from an interrupted download.
    return len > 50 * 1024 * 1024;
  }

  Future<String> downloadAndVerify({
    required ModelSpec spec,
    required bool userConfirmed,
    required void Function(ModelDownloadProgress progress) onProgress,
    String? optionalHfToken,
    bool Function()? isCancelled,
  }) async {
    final finalPath = await localPathFor(spec);
    final partFile = File('$finalPath.part');
    final finalFile = File(finalPath);

    final headers = <String, String>{};
    final token = optionalHfToken?.trim() ?? '';
    if (token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    await egressGate.downloadToFile(
      request: EgressRequest(
        method: 'GET',
        uri: Uri.parse(spec.downloadUrl),
        purpose: EgressPurpose.modelDownload,
        headers: headers,
        payloadPreview: 'Model download: ${spec.name} (${spec.formattedSize})',
        userConfirmed: userConfirmed,
      ),
      targetFile: partFile,
      expectedTotalBytes: spec.approxSizeBytes,
      isCancelled: isCancelled,
      onProgress: (received, total) {
        onProgress(
          ModelDownloadProgress(
            receivedBytes: received,
            totalBytes: total,
            stageLabel: 'Downloading ${spec.name}...',
          ),
        );
      },
    );

    if (spec.sha256.trim().isNotEmpty) {
      onProgress(
        ModelDownloadProgress(
          receivedBytes: await partFile.length(),
          totalBytes: await partFile.length(),
          stageLabel: 'Verifying SHA-256 checksum...',
        ),
      );
      final digest = await sha256.bind(partFile.openRead()).first;
      final actual = digest.toString().toLowerCase();
      if (actual != spec.sha256.toLowerCase()) {
        throw StateError(
          'Checksum mismatch! Expected ${spec.sha256.substring(0, 12)}... '
          'but got ${actual.substring(0, 12)}... File kept as .part for inspection.',
        );
      }
    }

    if (await finalFile.exists()) {
      await finalFile.delete();
    }
    await partFile.rename(finalPath);
    return finalPath;
  }

  Future<void> deleteAllModels() async {
    final dir = await modelsDirectory();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}
