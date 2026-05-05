import 'package:hive/hive.dart';

import '../../features/auth/domain/user.dart';
import '../../features/dashboard/domain/health_metrics.dart';

class UserRoleAdapter extends TypeAdapter<UserRole> {
  @override
  final int typeId = 0;

  @override
  UserRole read(BinaryReader reader) {
    final raw = reader.readString();
    return userRoleFromString(raw);
  }

  @override
  void write(BinaryWriter writer, UserRole obj) {
    writer.writeString(userRoleToString(obj));
  }
}

class UserProfileAdapter extends TypeAdapter<UserProfile> {
  @override
  final int typeId = 1;

  @override
  UserProfile read(BinaryReader reader) {
    final id = reader.readString();
    final name = reader.readString();
    final email = reader.readString();
    final phone = reader.readString();
    final passwordHash = reader.readString();
    final salt = reader.readString();
    final role = UserRole.values[reader.readInt()];
    return UserProfile(
      id: id,
      name: name,
      email: email,
      phone: phone,
      passwordHash: passwordHash,
      salt: salt,
      role: role,
    );
  }

  @override
  void write(BinaryWriter writer, UserProfile obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeString(obj.email);
    writer.writeString(obj.phone);
    writer.writeString(obj.passwordHash);
    writer.writeString(obj.salt);
    writer.writeInt(obj.role.index);
  }
}

class HealthMetricsAdapter extends TypeAdapter<HealthMetrics> {
  @override
  final int typeId = 2;

  @override
  HealthMetrics read(BinaryReader reader) {
    return HealthMetrics(
      heartRate: reader.readInt(),
      steps: reader.readInt(),
      calories: reader.readInt(),
      bloodOxygen: reader.readBool() ? reader.readInt() : null,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
    );
  }

  @override
  void write(BinaryWriter writer, HealthMetrics obj) {
    writer.writeInt(obj.heartRate);
    writer.writeInt(obj.steps);
    writer.writeInt(obj.calories);
    final hasBloodOxygen = obj.bloodOxygen != null;
    writer.writeBool(hasBloodOxygen);
    if (hasBloodOxygen) {
      writer.writeInt(obj.bloodOxygen!);
    }
    writer.writeInt(obj.updatedAt.millisecondsSinceEpoch);
  }
}
