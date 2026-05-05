import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/domain/user.dart';
import '../../auth/presentation/auth_controller.dart';

class AdminUserRecord {
  final String name;
  final String email;
  final String status;
  final String role;

  const AdminUserRecord({
    required this.name,
    required this.email,
    required this.status,
    required this.role,
  });
}

class AdminAuditEvent {
  final String title;
  final String detail;
  final String timestamp;
  final String severity;

  const AdminAuditEvent({
    required this.title,
    required this.detail,
    required this.timestamp,
    required this.severity,
  });
}

class AdminSettings {
  final bool twoFactor;
  final bool auditLogging;
  final bool maintenanceMode;
  final bool deviceSyncEnabled;
  final bool autoApproveReports;
  final List<AdminUserRecord> flaggedUsers;
  final List<AdminAuditEvent> auditEvents;

  const AdminSettings({
    this.twoFactor = true,
    this.auditLogging = true,
    this.maintenanceMode = false,
    this.deviceSyncEnabled = true,
    this.autoApproveReports = false,
    this.flaggedUsers = const [],
    this.auditEvents = const [],
  });

  AdminSettings copyWith({
    bool? twoFactor,
    bool? auditLogging,
    bool? maintenanceMode,
    bool? deviceSyncEnabled,
    bool? autoApproveReports,
    List<AdminUserRecord>? flaggedUsers,
    List<AdminAuditEvent>? auditEvents,
  }) {
    return AdminSettings(
      twoFactor: twoFactor ?? this.twoFactor,
      auditLogging: auditLogging ?? this.auditLogging,
      maintenanceMode: maintenanceMode ?? this.maintenanceMode,
      deviceSyncEnabled: deviceSyncEnabled ?? this.deviceSyncEnabled,
      autoApproveReports: autoApproveReports ?? this.autoApproveReports,
      flaggedUsers: flaggedUsers ?? this.flaggedUsers,
      auditEvents: auditEvents ?? this.auditEvents,
    );
  }
}

class AdminSettingsController extends StateNotifier<AdminSettings> {
  AdminSettingsController() : super(const AdminSettings());

  void setTwoFactor(bool value) => state = state.copyWith(twoFactor: value);

  void setAuditLogging(bool value) => state = state.copyWith(auditLogging: value);

  void setMaintenanceMode(bool value) => state = state.copyWith(maintenanceMode: value);

  void setDeviceSyncEnabled(bool value) => state = state.copyWith(deviceSyncEnabled: value);

  void setAutoApproveReports(bool value) => state = state.copyWith(autoApproveReports: value);

  void resolveUserIssue(String email) {
    final updated = state.flaggedUsers.where((user) => user.email != email).toList();
    state = state.copyWith(flaggedUsers: updated);
  }
}

final adminSettingsProvider = StateNotifierProvider<AdminSettingsController, AdminSettings>(
  (ref) => AdminSettingsController(),
);

final adminUsersProvider = FutureProvider<List<UserProfile>>((ref) async {
  return ref.watch(authRepositoryProvider).getAllUsers();
});

final adminUserRoleControllerProvider = Provider<AdminUserRoleController>(
  (ref) => AdminUserRoleController(ref),
);

class AdminUserRoleController {
  AdminUserRoleController(this.ref);

  final Ref ref;

  Future<void> setRole({
    required String email,
    required UserRole role,
  }) async {
    await ref.read(authRepositoryProvider).updateUserRole(email: email, role: role);
    ref.invalidate(adminUsersProvider);
    ref.invalidate(authControllerProvider);
  }
}
