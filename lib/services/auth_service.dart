import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/fixly_user.dart';
import 'local_store.dart';

/// Firebase Authentication & Cloud Firestore Integration Service.
class AuthService {
  AuthService._();
  static final instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  FixlyUser? get currentUser {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser != null) {
      final local = LocalStore.instance.currentUser;
      if (local != null && (local.id == firebaseUser.uid || local.email == firebaseUser.email)) {
        return local;
      }
      return FixlyUser(
        id: firebaseUser.uid,
        name: firebaseUser.displayName ?? (firebaseUser.email?.split('@').first ?? 'User'),
        email: firebaseUser.email ?? '',
        passwordHash: '',
        role: FixlyRole.citizen,
      );
    }
    return LocalStore.instance.currentUser;
  }

  Future<FixlyUser> signUp({
    required String name,
    required String email,
    required String password,
    required FixlyRole role,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim();

    try {
      // 1. Create User in Firebase Authentication
      final cred = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      final uid = cred.user!.uid;
      await cred.user?.updateDisplayName(trimmedName);

      final user = FixlyUser(
        id: uid,
        name: trimmedName,
        email: normalizedEmail,
        passwordHash: '',
        role: role,
        department: role == FixlyRole.employee ? 'Field Operations Department' : null,
      );

      // 2. Store User Document in Cloud Firestore
      await _firestore.collection('users').doc(uid).set({
        'id': uid,
        'name': trimmedName,
        'email': normalizedEmail,
        'role': role.name,
        'department': user.department,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 3. Sync local store session
      await LocalStore.instance.signUpWithDirectUser(user);

      return user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        // Fall back to sign in
        return signIn(normalizedEmail, password);
      }
      debugPrint('Firebase signUp error ($e), falling back to LocalStore');
      return LocalStore.instance.signUp(
        name: trimmedName,
        email: normalizedEmail,
        password: password,
        role: role,
      );
    } catch (e) {
      debugPrint('Firebase signUp generic error ($e), using LocalStore');
      return LocalStore.instance.signUp(
        name: trimmedName,
        email: normalizedEmail,
        password: password,
        role: role,
      );
    }
  }

  Future<FixlyUser> signIn(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();

    try {
      // 1. Attempt Firebase Auth sign-in
      final cred = await _auth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      final uid = cred.user!.uid;

      // 2. Fetch User Profile Document from Firestore
      FixlyUser user;
      try {
        final doc = await _firestore.collection('users').doc(uid).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          user = FixlyUser(
            id: uid,
            name: data['name'] as String? ?? (cred.user?.displayName ?? normalizedEmail.split('@').first),
            email: normalizedEmail,
            passwordHash: '',
            role: data['role'] == 'employee' ? FixlyRole.employee : FixlyRole.citizen,
            department: data['department'] as String?,
          );
        } else {
          user = FixlyUser(
            id: uid,
            name: cred.user?.displayName ?? normalizedEmail.split('@').first,
            email: normalizedEmail,
            passwordHash: '',
            role: FixlyRole.citizen,
          );
          await _firestore.collection('users').doc(uid).set({
            'id': uid,
            'name': user.name,
            'email': user.email,
            'role': user.role.name,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      } catch (e) {
        user = FixlyUser(
          id: uid,
          name: cred.user?.displayName ?? normalizedEmail.split('@').first,
          email: normalizedEmail,
          passwordHash: '',
          role: FixlyRole.citizen,
        );
      }

      await LocalStore.instance.signUpWithDirectUser(user);
      return user;
    } on FirebaseAuthException catch (e) {
      // If user does not exist in Firebase Auth, automatically sign up then sign in
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        try {
          return await signUp(
            name: normalizedEmail.split('@').first,
            email: normalizedEmail,
            password: password,
            role: FixlyRole.citizen,
          );
        } catch (_) {
          return LocalStore.instance.signIn(normalizedEmail, password);
        }
      }
      debugPrint('Firebase signIn error ($e), trying LocalStore');
      return LocalStore.instance.signIn(normalizedEmail, password);
    } catch (e) {
      debugPrint('Firebase signIn generic error ($e), trying LocalStore');
      return LocalStore.instance.signIn(normalizedEmail, password);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    try {
      await _auth.sendPasswordResetEmail(email: normalized);
    } catch (e) {
      debugPrint('sendPasswordResetEmail note: $e');
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {}
    await LocalStore.instance.signOut();
  }
}
