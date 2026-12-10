import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/fixly_report.dart';
import '../models/fixly_user.dart';

/// Optimized In-Memory cached store for fast startup and zero-lag rendering.
class LocalStore {
  LocalStore._();
  static final instance = LocalStore._();
  static const _usersKey = 'fixly_demo_users_v1';
  static const _sessionKey = 'fixly_demo_session_v1';
  static const _reportsKey = 'fixly_demo_reports_v1';
  final _uuid = const Uuid();

  late SharedPreferences _prefs;
  List<FixlyUser> _cachedUsers = [];
  List<FixlyReport> _cachedReports = [];
  String? _cachedSessionId;
  Directory? _cachedEvidenceDir;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _cachedSessionId = _prefs.getString(_sessionKey);

    final rawUsers = _prefs.getString(_usersKey);
    if (rawUsers != null && rawUsers.isNotEmpty) {
      try {
        final list = jsonDecode(rawUsers) as List<dynamic>;
        _cachedUsers = list.map((e) => FixlyUser.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) {
        _cachedUsers = [];
      }
    }

    final rawReports = _prefs.getString(_reportsKey);
    if (rawReports != null && rawReports.isNotEmpty) {
      try {
        final list = jsonDecode(rawReports) as List<dynamic>;
        _cachedReports = list.map((e) => FixlyReport.fromJson(Map<String, dynamic>.from(e as Map))).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } catch (_) {
        _cachedReports = [];
      }
    }

    // Pre-cache evidence folder directory in background
    getApplicationDocumentsDirectory().then((base) {
      _cachedEvidenceDir = Directory(p.join(base.path, 'fixly_evidence'))..createSync(recursive: true);
    });
  }

  String _passwordHash(String password, String id) =>
      sha256.convert(utf8.encode('$id:$password')).toString();

  List<FixlyUser> get users => List.unmodifiable(_cachedUsers);

  List<FixlyReport> get reports => List.unmodifiable(_cachedReports);

  FixlyUser? get currentUser {
    if (_cachedSessionId == null) return null;
    for (final u in _cachedUsers) {
      if (u.id == _cachedSessionId) return u;
    }
    return null;
  }

  Future<void> signUpWithDirectUser(FixlyUser user) async {
    final existingIndex = _cachedUsers.indexWhere((u) => u.id == user.id || u.email == user.email);
    if (existingIndex >= 0) {
      _cachedUsers[existingIndex] = user;
    } else {
      _cachedUsers = [..._cachedUsers, user];
    }
    _cachedSessionId = user.id;
    _prefs.setString(_usersKey, jsonEncode(_cachedUsers.map((e) => e.toJson()).toList()));
    _prefs.setString(_sessionKey, user.id);
  }

  Future<FixlyUser> signUp({
    required String name,
    required String email,
    required String password,
    required FixlyRole role,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (_cachedUsers.any((u) => u.email == normalized)) {
      throw StateError('This email is already registered on this device.');
    }
    final id = _uuid.v4();
    final user = FixlyUser(
      id: id, name: name.trim(), email: normalized,
      passwordHash: _passwordHash(password, id), role: role,
      department: role == FixlyRole.employee ? 'Demonstration department' : null,
    );

    _cachedUsers = [..._cachedUsers, user];
    _cachedSessionId = id;

    // Asynchronous background disk persistence
    _prefs.setString(_usersKey, jsonEncode(_cachedUsers.map((e) => e.toJson()).toList()));
    _prefs.setString(_sessionKey, id);

    return user;
  }

  Future<FixlyUser> signIn(String email, String password) async {
    final normalized = email.trim().toLowerCase();
    for (final user in _cachedUsers) {
      if (user.email == normalized && user.passwordHash == _passwordHash(password, user.id)) {
        _cachedSessionId = user.id;
        _prefs.setString(_sessionKey, user.id);
        return user;
      }
    }
    throw StateError('Email or password is incorrect.');
  }

  Future<void> signOut() async {
    _cachedSessionId = null;
    await _prefs.remove(_sessionKey);
  }

  Future<FixlyReport> addReport({
    required FixlyUser user,
    required String imagePath,
    required CaptureSource source,
    String description = '',
    String? category,
    double? latitude,
    double? longitude,
    double? gpsAccuracyM,
    DateTime? gpsCapturedAt,
  }) async {
    final id = _uuid.v4();
    final retained = await retainEvidence(imagePath, id);
    final report = FixlyReport(
      id: id, citizenId: user.id, evidencePath: retained, source: source,
      createdAt: DateTime.now(), description: description, category: category,
      latitude: latitude, longitude: longitude, gpsAccuracyM: gpsAccuracyM,
      gpsCapturedAt: gpsCapturedAt,
    );

    _cachedReports = [report, ..._cachedReports];

    // Asynchronous background disk persistence
    _prefs.setString(_reportsKey, jsonEncode(_cachedReports.map((r) => r.toJson()).toList()));

    // Synchronize report document to Cloud Firestore
    try {
      FirebaseFirestore.instance.collection('reports').doc(id).set({
        'id': id,
        'citizenId': user.id,
        'source': source.name,
        'category': category,
        'description': description,
        'latitude': latitude,
        'longitude': longitude,
        'status': report.status.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Firestore report sync note: $e');
    }

    return report;
  }

  Future<String> retainEvidence(String imagePath, String id) async {
    final Directory folder = _cachedEvidenceDir ??
        Directory(p.join((await getApplicationDocumentsDirectory()).path, 'fixly_evidence'))..createSync(recursive: true);
    final ext = p.extension(imagePath).isEmpty ? '.jpg' : p.extension(imagePath);
    final destination = p.join(folder.path, '$id$ext');
    final file = await File(imagePath).copy(destination);
    return file.path;
  }

  Future<void> updateReport(FixlyReport changed) async {
    _cachedReports = _cachedReports.map((r) => r.id == changed.id ? changed : r).toList();
    _prefs.setString(_reportsKey, jsonEncode(_cachedReports.map((r) => r.toJson()).toList()));

    // Synchronize updated report to Cloud Firestore
    try {
      FirebaseFirestore.instance.collection('reports').doc(changed.id).update({
        'status': changed.status.name,
        'resolutionNote': changed.resolutionNote,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Firestore update report note: $e');
    }
  }
}
