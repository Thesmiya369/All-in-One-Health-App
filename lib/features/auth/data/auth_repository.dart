import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../domain/user.dart';
import 'auth_local_data_source.dart';

class AuthRepository {
  AuthRepository(this.localDataSource);

  final AuthLocalDataSource localDataSource;

  static const String _seedAdminEmail = 'thesmiya@gmail.com';
  static const String _seedAdminPassword = 'Thesmiya@2003';
  static const String _seedAdminName = 'Thesmiya Admin';
  static const String _seedAdminPhone = '+91 00000 00000';

  static const Set<String> _adminEmails = {
    _seedAdminEmail,
    'admin@healthapp.local',
    'admin@example.com',
  };

  Future<UserProfile?> currentUser() async {
    await _ensureSeedAdmin();
    return localDataSource.getCurrentUser();
  }

  Future<UserProfile> signup({
    required String name,
    required String email,
    required String phone,
    required String password,
    UserRole role = UserRole.user,
  }) async {
    final users = await _ensureSeedAdmin();
    final normalizedEmail = email.trim().toLowerCase();
    if (!_isPlausibleEmail(normalizedEmail)) {
      throw Exception('Enter a valid email address.');
    }
    final existing = users.where((u) => u.email.toLowerCase() == normalizedEmail).isNotEmpty;
    if (existing) {
      throw Exception('An account with this email already exists.');
    }

    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final resolvedRole = _adminEmails.contains(normalizedEmail) ? UserRole.admin : role;

    final newUser = UserProfile(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      passwordHash: hash,
      salt: salt,
      role: resolvedRole,
    );

    users.add(newUser);
    await localDataSource.saveUsers(users);
    await localDataSource.setCurrentUser(newUser);
    return newUser;
  }

  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final users = await _ensureSeedAdmin();
    final normalizedEmail = email.trim().toLowerCase();
    if (!_isPlausibleEmail(normalizedEmail)) {
      throw Exception('Enter a valid email address.');
    }
    final user = users.firstWhere(
      (u) => u.email.toLowerCase() == normalizedEmail,
      orElse: () => throw Exception('No account found for this email.'),
    );

    final hash = _hashPassword(password, user.salt);
    if (hash != user.passwordHash) {
      throw Exception('Invalid password.');
    }

    await localDataSource.setCurrentUser(user);
    return user;
  }

  Future<void> logout() async {
    await localDataSource.setCurrentUser(null);
  }

  Future<List<UserProfile>> getAllUsers() async {
    final users = await _ensureSeedAdmin();
    users.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return users;
  }

  Future<void> updateUserRole({
    required String email,
    required UserRole role,
  }) async {
    final users = await _ensureSeedAdmin();
    final normalizedEmail = email.trim().toLowerCase();
    final index = users.indexWhere((u) => u.email.toLowerCase() == normalizedEmail);
    if (index == -1) {
      throw Exception('User not found.');
    }

    final existing = users[index];
    final updated = UserProfile(
      id: existing.id,
      name: existing.name,
      email: existing.email,
      phone: existing.phone,
      passwordHash: existing.passwordHash,
      salt: existing.salt,
      role: role,
    );
    users[index] = updated;
    await localDataSource.saveUsers(users);

    final currentUser = await localDataSource.getCurrentUser();
    if (currentUser != null && currentUser.email.toLowerCase() == normalizedEmail) {
      await localDataSource.setCurrentUser(updated);
    }
  }

  String _generateSalt() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    return base64Encode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  bool _isPlausibleEmail(String email) {
    final pattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return pattern.hasMatch(email);
  }

  Future<List<UserProfile>> _ensureSeedAdmin() async {
    final users = await localDataSource.getUsers();
    final existingIndex = users.indexWhere((u) => u.email.toLowerCase() == _seedAdminEmail);

    if (existingIndex == -1) {
      final salt = _generateSalt();
      final passwordHash = _hashPassword(_seedAdminPassword, salt);
      users.add(
        UserProfile(
          id: 'seed-admin',
          name: _seedAdminName,
          email: _seedAdminEmail,
          phone: _seedAdminPhone,
          passwordHash: passwordHash,
          salt: salt,
          role: UserRole.admin,
        ),
      );
      await localDataSource.saveUsers(users);
      return users;
    }

    final existingUser = users[existingIndex];
    final existingHasPassword = existingUser.passwordHash.isNotEmpty && existingUser.salt.isNotEmpty;
    final fallbackSalt = _generateSalt();
    final fallbackPasswordHash = _hashPassword(_seedAdminPassword, fallbackSalt);
    final seededUser = UserProfile(
      id: existingUser.id,
      name: existingUser.name.isEmpty ? _seedAdminName : existingUser.name,
      email: _seedAdminEmail,
      phone: existingUser.phone.isEmpty ? _seedAdminPhone : existingUser.phone,
      passwordHash: existingHasPassword ? existingUser.passwordHash : fallbackPasswordHash,
      salt: existingHasPassword ? existingUser.salt : fallbackSalt,
      role: UserRole.admin,
    );

    users[existingIndex] = seededUser;
    await localDataSource.saveUsers(users);
    return users;
  }
}
