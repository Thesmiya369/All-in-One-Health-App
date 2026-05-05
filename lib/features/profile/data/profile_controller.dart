import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/hive_service.dart';
import 'profile_api_service.dart';

class FamilyHistoryEntry {
  const FamilyHistoryEntry({
    required this.condition,
    required this.relationship,
  });

  final String condition;
  final String relationship;

  Map<String, dynamic> toMap() => {
        'condition': condition,
        'relationship': relationship,
      };

  factory FamilyHistoryEntry.fromMap(Map<dynamic, dynamic> map) {
    return FamilyHistoryEntry(
      condition: (map['condition'] ?? '').toString(),
      relationship: (map['relationship'] ?? '').toString(),
    );
  }
}

class HealthGoalEntry {
  const HealthGoalEntry({
    required this.name,
    this.currentState = '',
    this.target = '',
  });

  final String name;
  final String currentState;
  final String target;

  Map<String, dynamic> toMap() => {
        'name': name,
        'currentState': currentState,
        'target': target,
      };

  factory HealthGoalEntry.fromMap(Map<dynamic, dynamic> map) {
    return HealthGoalEntry(
      name: (map['name'] ?? '').toString(),
      currentState: (map['currentState'] ?? '').toString(),
      target: (map['target'] ?? '').toString(),
    );
  }
}

class HealthProfileData {
  const HealthProfileData({
    this.fullName = '',
    this.age,
    this.gender = '',
    this.heightCm,
    this.weightKg,
    this.bloodGroup = '',
    this.smokingHabit = 'No',
    this.alcoholConsumption = 'No',
    this.existingConditions = const <String>[],
    this.otherCondition = '',
    this.allergies = '',
    this.medications = const <String>[],
    this.familyHistory = const <FamilyHistoryEntry>[],
    this.familyHistoryNone = false,
    this.includeHealthRecordsForAi = true,
    this.includeActivityTrackingForAi = true,
    this.includeSleepMetrics = true,
    this.includeWaterTracking = true,
    this.includeStepTracking = true,
    this.healthGoals = const <HealthGoalEntry>[],
    this.lastUpdated,
  });

  final String fullName;
  final int? age;
  final String gender;
  final double? heightCm;
  final double? weightKg;
  final String bloodGroup;
  final String smokingHabit;
  final String alcoholConsumption;
  final List<String> existingConditions;
  final String otherCondition;
  final String allergies;
  final List<String> medications;
  final List<FamilyHistoryEntry> familyHistory;
  final bool familyHistoryNone;
  final bool includeHealthRecordsForAi;
  final bool includeActivityTrackingForAi;
  final bool includeSleepMetrics;
  final bool includeWaterTracking;
  final bool includeStepTracking;
  final List<HealthGoalEntry> healthGoals;
  final DateTime? lastUpdated;

  bool get hasData => fullName.trim().isNotEmpty || (age != null && age! > 0);

  Map<String, dynamic> toMap() => {
        'fullName': fullName,
        'age': age,
        'gender': gender,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'bloodGroup': bloodGroup,
        'smokingHabit': smokingHabit,
        'alcoholConsumption': alcoholConsumption,
        'existingConditions': existingConditions,
        'otherCondition': otherCondition,
        'allergies': allergies,
        'medications': medications,
        'familyHistory': familyHistory.map((e) => e.toMap()).toList(),
        'familyHistoryNone': familyHistoryNone,
        'includeHealthRecordsForAi': includeHealthRecordsForAi,
        'includeActivityTrackingForAi': includeActivityTrackingForAi,
        'includeSleepMetrics': includeSleepMetrics,
        'includeWaterTracking': includeWaterTracking,
        'includeStepTracking': includeStepTracking,
        'healthGoals': healthGoals.map((entry) => entry.toMap()).toList(),
        'lastUpdated': lastUpdated?.toIso8601String(),
      };

  factory HealthProfileData.fromMap(Map<dynamic, dynamic> map) {
    final familyHistoryRaw = (map['familyHistory'] as List?) ?? const <dynamic>[];
    return HealthProfileData(
      fullName: (map['fullName'] ?? '').toString(),
      age: map['age'] is num ? (map['age'] as num).toInt() : null,
      gender: (map['gender'] ?? '').toString(),
      heightCm: map['heightCm'] is num ? (map['heightCm'] as num).toDouble() : null,
      weightKg: map['weightKg'] is num ? (map['weightKg'] as num).toDouble() : null,
      bloodGroup: (map['bloodGroup'] ?? '').toString(),
      smokingHabit: (map['smokingHabit'] ?? 'No').toString(),
      alcoholConsumption: (map['alcoholConsumption'] ?? 'No').toString(),
      existingConditions: ((map['existingConditions'] as List?) ?? const <dynamic>[])
          .map((entry) => entry.toString())
          .toList(),
      otherCondition: (map['otherCondition'] ?? '').toString(),
      allergies: (map['allergies'] ?? '').toString(),
      medications:
          ((map['medications'] as List?) ?? const <dynamic>[]).map((entry) => entry.toString()).toList(),
      familyHistory: familyHistoryRaw
          .whereType<Map>()
          .map((entry) => FamilyHistoryEntry.fromMap(Map<dynamic, dynamic>.from(entry)))
          .toList(),
      familyHistoryNone: map['familyHistoryNone'] == true,
      includeHealthRecordsForAi: map['includeHealthRecordsForAi'] != false,
      includeActivityTrackingForAi: map['includeActivityTrackingForAi'] != false,
      includeSleepMetrics: map['includeSleepMetrics'] != false,
      includeWaterTracking: map['includeWaterTracking'] != false,
      includeStepTracking: map['includeStepTracking'] != false,
      healthGoals: ((map['healthGoals'] as List?) ?? const <dynamic>[]).map((entry) {
        if (entry is Map) {
          return HealthGoalEntry.fromMap(Map<dynamic, dynamic>.from(entry));
        }
        return HealthGoalEntry(name: entry.toString());
      }).toList(),
      lastUpdated: DateTime.tryParse((map['lastUpdated'] ?? '').toString()),
    );
  }
}

class ProfileState {
  const ProfileState({
    this.isLoading = true,
    this.profile = const HealthProfileData(),
    this.error,
  });

  final bool isLoading;
  final HealthProfileData profile;
  final String? error;

  ProfileState copyWith({
    bool? isLoading,
    HealthProfileData? profile,
    String? error,
    bool clearError = false,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      profile: profile ?? this.profile,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ProfileController extends StateNotifier<ProfileState> {
  ProfileController(this._api) : super(const ProfileState()) {
    _load();
  }

  static const String _profileKey = 'health_profile_data';
  final ProfileApiService _api;

  Future<void> _load() async {
    try {
      var profile = await _loadLocalProfile();
      String? remoteSyncError;

      if (_api.isConfigured) {
        try {
          final remoteProfile = await _api.fetchProfile();
          profile = remoteProfile;
          await _saveLocalProfile(remoteProfile);
        } catch (error) {
          remoteSyncError = error.toString().replaceFirst('Exception: ', '');
        }
      }

      state = state.copyWith(
        isLoading: false,
        profile: profile,
        error: remoteSyncError,
        clearError: remoteSyncError == null,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> saveProfile(HealthProfileData profile) async {
    final next = HealthProfileData(
      fullName: profile.fullName,
      age: profile.age,
      gender: profile.gender,
      heightCm: profile.heightCm,
      weightKg: profile.weightKg,
      bloodGroup: profile.bloodGroup,
      smokingHabit: profile.smokingHabit,
      alcoholConsumption: profile.alcoholConsumption,
      existingConditions: profile.existingConditions,
      otherCondition: profile.otherCondition,
      allergies: profile.allergies,
      medications: profile.medications,
      familyHistory: profile.familyHistory,
      familyHistoryNone: profile.familyHistoryNone,
      includeHealthRecordsForAi: profile.includeHealthRecordsForAi,
      includeActivityTrackingForAi: profile.includeActivityTrackingForAi,
      includeSleepMetrics: profile.includeSleepMetrics,
      includeWaterTracking: profile.includeWaterTracking,
      includeStepTracking: profile.includeStepTracking,
      healthGoals: profile.healthGoals,
      lastUpdated: DateTime.now(),
    );

    await _saveLocalProfile(next);
    state = state.copyWith(profile: next, clearError: true);

    if (_api.isConfigured) {
      try {
        await _api.pushProfile(next);
      } catch (error) {
        state = state.copyWith(
          error:
              'Saved locally, but backend sync failed: ${error.toString().replaceFirst('Exception: ', '')}',
        );
      }
    }
  }

  Future<HealthProfileData> _loadLocalProfile() async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    final raw = box.get(_profileKey);
    if (raw is Map) {
      return HealthProfileData.fromMap(Map<dynamic, dynamic>.from(raw));
    }
    return const HealthProfileData();
  }

  Future<void> _saveLocalProfile(HealthProfileData profile) async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    await box.put(_profileKey, profile.toMap());
  }
}

final profileProvider = StateNotifierProvider<ProfileController, ProfileState>(
  (ref) => ProfileController(ProfileApiService()),
);

final profileForAiProvider = Provider<Map<String, dynamic>>((ref) {
  return ref.watch(profileProvider).profile.toMap();
});
