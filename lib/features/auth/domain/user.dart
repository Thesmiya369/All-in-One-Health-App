enum UserRole { user, admin }

UserRole userRoleFromString(String? value) {
  switch (value) {
    case 'admin':
      return UserRole.admin;
    case 'user':
    default:
      return UserRole.user;
  }
}

String userRoleToString(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return 'admin';
    case UserRole.user:
    default:
      return 'user';
  }
}

class UserProfile {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String passwordHash;
  final String salt;
  final UserRole role;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.passwordHash = '',
    this.salt = '',
    this.role = UserRole.user,
  });

  String get initials {
    final parts = name.split(' ').where((p) => p.trim().isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    final first = parts.first[0].toUpperCase();
    final second = parts.length > 1 ? parts[1][0].toUpperCase() : '';
    return '$first$second';
  }

  bool get isAdmin => role == UserRole.admin;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'passwordHash': passwordHash,
        'salt': salt,
        'role': userRoleToString(role),
      };

  factory UserProfile.fromMap(Map<dynamic, dynamic> map) {
    final id = (map['id'] ?? map['uid'] ?? '').toString();
    return UserProfile(
        id: id,
        name: (map['name'] ?? map['username'] ?? '').toString(),
        email: (map['email'] ?? '').toString(),
        phone: (map['phone'] ?? '').toString(),
        passwordHash: (map['passwordHash'] ?? '').toString(),
        salt: (map['salt'] ?? '').toString(),
        role: userRoleFromString(map['role'] as String?),
      );
  }
}
