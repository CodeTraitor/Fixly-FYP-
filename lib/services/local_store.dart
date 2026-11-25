import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/fixly_report.dart';
import '../models/fixly_user.dart';

/// Local-only DEVELOPMENT store. Not secure authentication, not Firebase, and
/// not appropriate for a production multi-device deployment.
class LocalStore {
  LocalStore._();
  static final instance = LocalStore._();
  static const _usersKey = 'fixly_demo_users_v1';
  static const _sessionKey = 'fixly_demo_session_v1';
  static const _reportsKey = 'fixly_demo_reports_v1';
  final _uuid = const Uuid();
  late SharedPreferences _prefs;

  Future<void> initialize() async { _prefs = await SharedPreferences.getInstance(); }

  String _passwordHash(String password, String id) =>
      sha256.convert(utf8.encode('$id:$password')).toString();

  List<FixlyUser> get users =>
      (jsonDecode(_prefs.getString(_usersKey) ?? '[]') as List<dynamic>)
          .map((e) => FixlyUser.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

  FixlyUser? get currentUser {
    final id = _prefs.getString(_sessionKey);
    if (id == null) return null;
    for (final u in users) { if (u.id == id) return u; }
    return null;
  }

  Future<FixlyUser> signUp({
    required String name,
    required String email,
    required String password,
    required FixlyRole role,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (users.any((u) => u.email == normalized)) {
      throw StateError('This email is already registered on this device.');
    }
    final id = _uuid.v4();
    final user = FixlyUser(
      id: id, name: name.trim(), email: normalized,
      passwordHash: _passwordHash(password, id), role: role,
      // Demonstration only. Real employee accounts must require approval.
      department: role == FixlyRole.employee ? 'Demonstration department' : null,
    );
    await _prefs.setString(_usersKey, jsonEncode([...users, user].map((e) => e.toJson()).toList()));
    await _prefs.setString(_sessionKey, id);
    return user;
  }

  Future<FixlyUser> signIn(String email, String password) async {
    final normalized = email.trim().toLowerCase();
    for (final user in users) {
      if (user.email == normalized && user.passwordHash == _passwordHash(password, user.id)) {
        await _prefs.setString(_sessionKey, user.id);
        return user;
      }
    }
    throw StateError('Email or password is incorrect.');
  }

  Future<void> signOut() async {
    await _prefs.remove(_sessionKey);
  }

  List<FixlyReport> get reports =>
      (jsonDecode(_prefs.getString(_reportsKey) ?? '[]') as List<dynamic>)
          .map((e) => FixlyReport.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList()
        ..sort((a,b)=>b.createdAt.compareTo(a.createdAt));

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
    final next = [...reports, report];
    await _prefs.setString(_reportsKey, jsonEncode(next.map((r)=>r.toJson()).toList()));
    return report;
  }

  Future<String> retainEvidence(String imagePath, String id) async {
    final base = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(base.path, 'fixly_evidence'));
    await folder.create(recursive: true);
    final ext = p.extension(imagePath).isEmpty ? '.jpg' : p.extension(imagePath);
    final destination = p.join(folder.path, '$id$ext');
    final file = await File(imagePath).copy(destination);
    return file.path;
  }

  Future<void> updateReport(FixlyReport changed) async {
    final next = reports.map((r) => r.id == changed.id ? changed : r).toList();
    await _prefs.setString(_reportsKey, jsonEncode(next.map((r) => r.toJson()).toList()));
  }
}
