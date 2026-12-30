import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../egress/egress_gate.dart';

/// Local-first persistence seam.
///
/// Stores ideas, stage outputs, Academy progress, and egress audit log in the
/// app's private support directory. Designed behind an interface so encrypted
/// SQLite + OS keystore key storage can drop straight in.
class AppStore {
  AppStore._(this._file);

  final File _file;
  Map<String, dynamic> _data = {};

  static Future<AppStore> open() async {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/ip_clinic_state.json');
    final store = AppStore._(file);
    await store._load();
    return store;
  }

  /// In-memory store for unit and widget tests.
  static AppStore inMemory() => AppStore._(File(''));

  Future<void> _load() async {
    if (_file.path.isEmpty) return;
    if (await _file.exists()) {
      try {
        final raw = await _file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _data = decoded;
        }
      } catch (_) {
        _data = {};
      }
    }
  }

  Future<void> _save() async {
    if (_file.path.isEmpty) return;
    await _file.parent.create(recursive: true);
    await _file.writeAsString(jsonEncode(_data), flush: true);
  }

  PrivacyMode get privacyMode {
    final raw = _data['privacyMode'] as String?;
    return PrivacyMode.values.firstWhere(
      (m) => m.name == raw,
      orElse: () => PrivacyMode.localOnly,
    );
  }

  Future<void> setPrivacyMode(PrivacyMode mode) async {
    _data['privacyMode'] = mode.name;
    await _save();
  }

  String? get savedModelPath => _data['savedModelPath'] as String?;

  Future<void> setSavedModelPath(String? path) async {
    if (path == null) {
      _data.remove('savedModelPath');
    } else {
      _data['savedModelPath'] = path;
    }
    await _save();
  }

  Map<String, dynamic>? get activeIdea =>
      _data['activeIdea'] as Map<String, dynamic>?;

  Future<void> setActiveIdea(Map<String, dynamic>? idea) async {
    if (idea == null) {
      _data.remove('activeIdea');
    } else {
      _data['activeIdea'] = idea;
    }
    await _save();
  }

  Map<String, dynamic> get stageResults =>
      Map<String, dynamic>.from(_data['stageResults'] as Map? ?? const {});

  Future<void> setStageResults(Map<String, dynamic> results) async {
    _data['stageResults'] = results;
    await _save();
  }

  List<String> get completedAcademyModules =>
      List<String>.from(_data['completedAcademyModules'] as List? ?? const []);

  Future<void> setCompletedAcademyModules(List<String> ids) async {
    _data['completedAcademyModules'] = ids;
    await _save();
  }

  List<EgressLogEntry> get egressLog {
    final raw = _data['egressLog'] as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((m) => EgressLogEntry.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  Future<void> setEgressLog(List<EgressLogEntry> entries) async {
    _data['egressLog'] = entries.map((e) => e.toJson()).toList();
    await _save();
  }

  bool get onboardingDone => _data['onboardingDone'] as bool? ?? false;

  Future<void> setOnboardingDone(bool value) async {
    _data['onboardingDone'] = value;
    await _save();
  }

  List<Map<String, dynamic>> get retrievedPapers {
    final raw = _data['retrievedPapers'] as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  Future<void> setRetrievedPapers(List<Map<String, dynamic>> papers) async {
    _data['retrievedPapers'] = papers;
    await _save();
  }

  Map<String, dynamic>? get protectionTriage =>
      _data['protectionTriage'] as Map<String, dynamic>?;

  Future<void> setProtectionTriage(Map<String, dynamic>? triage) async {
    if (triage == null) {
      _data.remove('protectionTriage');
    } else {
      _data['protectionTriage'] = triage;
    }
    await _save();
  }

  Map<String, dynamic>? get featureComparison =>
      _data['featureComparison'] as Map<String, dynamic>?;

  Future<void> setFeatureComparison(Map<String, dynamic>? comparison) async {
    if (comparison == null) {
      _data.remove('featureComparison');
    } else {
      _data['featureComparison'] = comparison;
    }
    await _save();
  }

  Map<String, dynamic> get academyState =>
      Map<String, dynamic>.from(_data['academyState'] as Map? ?? const {});

  Future<void> setAcademyState(Map<String, dynamic> state) async {
    _data['academyState'] = state;
    await _save();
  }

  /// "Delete everything" removes stored data, logs, and local state file.
  Future<void> deleteEverything() async {
    _data = {};
    if (_file.path.isNotEmpty && await _file.exists()) {
      await _file.delete();
    }
  }
}
