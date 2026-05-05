import 'package:hive/hive.dart';

import '../../../core/storage/hive_service.dart';
import '../domain/user.dart';

class AuthLocalDataSource {
  static const String _boxName = 'auth_box';
  static const String _usersKey = 'users';
  static const String _currentUserKey = 'current_user';
  static const String _currentUserEmailKey = 'current_user_email';

  Future<Box> _openBox() async {
    return HiveService.openBox(_boxName);
  }

  Future<List<UserProfile>> getUsers() async {
    final box = await _openBox();
    final raw = box.get(_usersKey, defaultValue: <dynamic>[]);
    if (raw is! List) return <UserProfile>[];

    final users = <UserProfile>[];
    for (final item in raw) {
      if (item is UserProfile) {
        users.add(item);
      } else if (item is Map) {
        users.add(UserProfile.fromMap(Map<dynamic, dynamic>.from(item)));
      }
    }
    final normalized = <String, UserProfile>{};
    for (final user in users) {
      final email = user.email.trim().toLowerCase();
      if (email.isEmpty) continue;
      normalized[email] = UserProfile(
        id: user.id,
        name: user.name.trim(),
        email: email,
        phone: user.phone.trim(),
        passwordHash: user.passwordHash,
        salt: user.salt,
        role: user.role,
      );
    }
    final result = normalized.values.toList()
      ..sort((a, b) => a.email.compareTo(b.email));
    await saveUsers(result);
    return result;
  }

  Future<void> saveUsers(List<UserProfile> users) async {
    final box = await _openBox();
    await box.put(_usersKey, users.map((user) => user.toMap()).toList());
  }

  Future<UserProfile?> getCurrentUser() async {
    final box = await _openBox();
    final users = await getUsers();
    final storedEmail = (box.get(_currentUserEmailKey) ?? '').toString().trim().toLowerCase();
    if (storedEmail.isNotEmpty) {
      for (final user in users) {
        if (user.email.toLowerCase() == storedEmail) {
          return user;
        }
      }
    }

    final legacy = box.get(_currentUserKey);
    if (legacy is UserProfile) {
      final email = legacy.email.trim().toLowerCase();
      if (email.isNotEmpty) {
        await box.put(_currentUserEmailKey, email);
        await box.delete(_currentUserKey);
        for (final user in users) {
          if (user.email.toLowerCase() == email) {
            return user;
          }
        }
      }
    }
    if (legacy is Map) {
      final profile = UserProfile.fromMap(Map<dynamic, dynamic>.from(legacy));
      final email = profile.email.trim().toLowerCase();
      if (email.isNotEmpty) {
        await box.put(_currentUserEmailKey, email);
        await box.delete(_currentUserKey);
        for (final user in users) {
          if (user.email.toLowerCase() == email) {
            return user;
          }
        }
      }
    }
    return null;
  }

  Future<void> setCurrentUser(UserProfile? user) async {
    final box = await _openBox();
    if (user == null) {
      await box.delete(_currentUserEmailKey);
      await box.delete(_currentUserKey);
    } else {
      await box.put(_currentUserEmailKey, user.email.trim().toLowerCase());
      await box.delete(_currentUserKey);
    }
  }
}
