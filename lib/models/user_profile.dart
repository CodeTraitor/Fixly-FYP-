/// Role stored on the Firestore `users/{uid}` document.
///
/// Only [citizen] and [employee] use the mobile app. Department
/// officer/admin accounts exist for the web dashboards; if one signs
/// in here (e.g. via Google) the app signs it back out with a clear
/// message instead of guessing a mobile role for it.
enum UserRole { citizen, employee }

extension UserRoleX on UserRole {
  /// Value written to / read from Firestore.
  String get firestoreValue => name;

  String get label => this == UserRole.citizen ? 'Citizen' : 'Employee';
}

/// Signed-in user as the UI needs it: identity plus Firestore role.
class AuthUserProfile {
  const AuthUserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
}
