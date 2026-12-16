import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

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

  Future<FixlyUser?> signInWithGoogle({required FixlyRole role}) async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        // User canceled Google account selection
        return null;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final cred = await _auth.signInWithCredential(credential);
      final uid = cred.user!.uid;
      final email = cred.user!.email ?? googleUser.email;
      final name = cred.user!.displayName ?? googleUser.displayName ?? email.split('@').first;

      FixlyUser user;
      try {
        final doc = await _firestore.collection('users').doc(uid).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          user = FixlyUser(
            id: uid,
            name: data['name'] as String? ?? name,
            email: email,
            passwordHash: '',
            role: data['role'] == 'employee' ? FixlyRole.employee : role,
            department: data['department'] as String?,
          );
        } else {
          user = FixlyUser(
            id: uid,
            name: name,
            email: email,
            passwordHash: '',
            role: role,
          );
          await _firestore.collection('users').doc(uid).set({
            'id': uid,
            'name': name,
            'email': email,
            'role': role.name,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      } catch (e) {
        user = FixlyUser(
          id: uid,
          name: name,
          email: email,
          passwordHash: '',
          role: role,
        );
      }

      await LocalStore.instance.signUpWithDirectUser(user);
      return user;
    } catch (e) {
      debugPrint('Google Sign-In Exception: $e');
      rethrow;
    }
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

      // 2. Store User Profile Document in Cloud Firestore Database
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
        throw StateError('This email is already registered. Please sign in instead.');
      } else if (e.code == 'weak-password') {
        throw StateError('Password is too weak. Please use a stronger password.');
      } else if (e.code == 'invalid-email') {
        throw StateError('Invalid email address format.');
      }
      throw StateError(e.message ?? 'Registration failed. Please try again.');
    } catch (e) {
      if (e is StateError) rethrow;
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

      // 2. Fetch User Profile Document from Cloud Firestore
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
      if (e.code == 'user-not-found') {
        throw StateError('Account not found. Please sign up first before signing in.');
      } else if (e.code == 'wrong-password') {
        throw StateError('Incorrect password. Please try again.');
      } else if (e.code == 'invalid-credential') {
        try {
          return await LocalStore.instance.signIn(normalizedEmail, password);
        } catch (_) {
          throw StateError('Account not found or password incorrect. Please sign up first.');
        }
      } else if (e.code == 'user-disabled') {
        throw StateError('This account has been disabled.');
      }
      throw StateError(e.message ?? 'Sign in failed. Please try again.');
    } catch (e) {
      if (e is StateError) rethrow;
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
