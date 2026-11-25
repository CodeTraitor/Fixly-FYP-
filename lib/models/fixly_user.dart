enum FixlyRole { citizen, employee }

extension RoleLabel on FixlyRole {
  String get title => this == FixlyRole.citizen ? 'Citizen' : 'Field employee';
}

class FixlyUser {
  final String id;
  final String name;
  final String email;
  final String passwordHash;
  final FixlyRole role;
  final String? department;

  const FixlyUser({
    required this.id,
    required this.name,
    required this.email,
    required this.passwordHash,
    required this.role,
    this.department,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'passwordHash': passwordHash,
        'role': role.name,
        'department': department,
      };

  factory FixlyUser.fromJson(Map<String, dynamic> json) => FixlyUser(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        passwordHash: json['passwordHash'] as String,
        role: json['role'] == 'employee' ? FixlyRole.employee : FixlyRole.citizen,
        department: json['department'] as String?,
      );
}
