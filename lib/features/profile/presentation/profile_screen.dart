import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/profile_controller.dart';

const _genderOptions = ['Male', 'Female', 'Non-binary', 'Prefer not to say'];
const _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];
const _habitOptions = ['No', 'Occasionally', 'Weekly', 'Daily'];
const _conditions = ['Diabetes', 'Hypertension', 'Thyroid', 'PCOS', 'Heart disease', 'Asthma', 'Other', 'None'];
const _familyConditions = ['Diabetes', 'Heart disease', 'Cancer', 'Genetic disorders', 'Other', 'None'];
const _goals = ['Weight loss', 'Weight gain', 'Improve sleep', 'Manage disease', 'General fitness'];

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _medicationsController = TextEditingController();
  final _otherConditionController = TextEditingController();
  final _customGoalController = TextEditingController();

  String _gender = '';
  String _bloodGroup = '';
  String _smokingHabit = _habitOptions.first;
  String _alcoholHabit = _habitOptions.first;
  final Set<String> _existingConditions = <String>{};
  final Map<String, TextEditingController> _familyControllers = {
    for (final item in _familyConditions.where((item) => item != 'None')) item: TextEditingController(),
  };
  final Set<String> _selectedFamilyConditions = <String>{};
  bool _familyHistoryNone = false;
  final Set<String> _healthGoals = <String>{};
  final Map<String, TextEditingController> _goalCurrentControllers = <String, TextEditingController>{};
  final Map<String, TextEditingController> _goalTargetControllers = <String, TextEditingController>{};
  int _currentStep = 0;
  bool _editing = false;
  bool _seededFromState = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _allergiesController.dispose();
    _medicationsController.dispose();
    _otherConditionController.dispose();
    _customGoalController.dispose();
    for (final controller in _familyControllers.values) {
      controller.dispose();
    }
    for (final controller in _goalCurrentControllers.values) {
      controller.dispose();
    }
    for (final controller in _goalTargetControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final authUser = ref.watch(authControllerProvider).user;
    if (!_seededFromState && !profileState.isLoading) {
      _populateFromProfile(profileState.profile, fallbackName: authUser?.name ?? '');
      _editing = !profileState.profile.hasData;
      _seededFromState = true;
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Health Profile',
            subtitle: 'Structured personal, lifestyle, and medical context for AI-based health analysis.',
          ),
          const SizedBox(height: 16),
          if (profileState.error != null) ...[
            GlassCard(
              child: Text(profileState.error!, style: const TextStyle(color: AppColors.danger)),
            ),
            const SizedBox(height: 16),
          ],
          if (profileState.isLoading)
            const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
          else ...[
            if (!_editing && profileState.profile.hasData) ...[
              _profileSummary(profileState.profile),
            ] else ...[
              _wizardCard(profileState.profile),
            ],
          ],
        ],
      ),
    );
  }

  Widget _summaryHeader(HealthProfileData profile) {
    return GlassCard(
      color: const Color(0xFFF7FBF8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.hasData ? 'Profile summary available' : 'Profile setup required',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  profile.lastUpdated == null
                      ? 'Complete the guided profile to unlock stronger AI health context.'
                      : 'Last updated ${DateFormat('dd MMM yyyy, hh:mm a').format(profile.lastUpdated!)}',
                  style: const TextStyle(color: AppColors.sage700),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () {
              setState(() {
                _editing = true;
              });
            },
            icon: Icon(profile.hasData ? Icons.edit_outlined : Icons.play_arrow_outlined),
            label: Text(profile.hasData ? 'Edit Profile' : 'Start Setup'),
          ),
        ],
      ),
    );
  }

  Widget _profileSummary(HealthProfileData profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _summaryCard(
          title: 'Basic Information',
          onEdit: () => _openStep(0),
          lines: [
            'Name: ${profile.fullName}',
            'Age: ${profile.age ?? '-'}',
            'Gender: ${profile.gender.isEmpty ? '-' : profile.gender}',
            'Height / Weight: ${profile.heightCm?.toStringAsFixed(0) ?? '-'} cm / ${profile.weightKg?.toStringAsFixed(0) ?? '-'} kg',
            'Blood Group: ${profile.bloodGroup.isEmpty ? '-' : profile.bloodGroup}',
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Lifestyle',
          onEdit: () => _openStep(1),
          lines: [
            'Smoking: ${profile.smokingHabit}',
            'Alcohol: ${profile.alcoholConsumption}',
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Medical History',
          onEdit: () => _openStep(2),
          lines: [
            'Conditions: ${profile.existingConditions.isEmpty ? 'None selected' : profile.existingConditions.join(', ')}',
            'Allergies: ${profile.allergies.trim().isEmpty ? 'Optional / not provided' : profile.allergies}',
            'Medications: ${profile.medications.isEmpty ? 'Optional / not provided' : profile.medications.join(', ')}',
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Family History',
          onEdit: () => _openStep(3),
          lines: profile.familyHistoryNone
              ? ['Family history: None']
              : (profile.familyHistory.isEmpty
                  ? ['Family history: Optional / not provided']
                  : profile.familyHistory.map((item) => '${item.condition} - ${item.relationship}').toList()),
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Health Goals',
          onEdit: () => _openStep(4),
          lines: [
            profile.healthGoals.isEmpty
                ? 'No goals selected yet'
                : profile.healthGoals.map((goal) {
                    final current = goal.currentState.trim().isEmpty ? '' : ' | Current: ${goal.currentState}';
                    final target = goal.target.trim().isEmpty ? '' : ' | Target: ${goal.target}';
                    return '${goal.name}$current$target';
                  }).toList().join('\n'),
          ],
        ),
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required List<String> lines,
    required VoidCallback onEdit,
  }) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
              TextButton(onPressed: onEdit, child: const Text('Edit')),
            ],
          ),
          const SizedBox(height: 10),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(line, style: const TextStyle(color: AppColors.sage700)),
            ),
        ],
      ),
    );
  }

  Widget _wizardCard(HealthProfileData profile) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Step ${_currentStep + 1} of 5', style: const TextStyle(color: AppColors.sage700, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (_currentStep + 1) / 5,
              minHeight: 10,
              backgroundColor: AppColors.sage100,
              color: AppColors.sage500,
            ),
          ),
          const SizedBox(height: 18),
          IndexedStack(
            index: _currentStep,
            children: [
              _basicStep(),
              _lifestyleStep(),
              _medicalStep(),
              _familyHistoryStep(),
              _goalsStep(),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (_currentStep > 0)
                OutlinedButton(
                  onPressed: () => setState(() => _currentStep--),
                  child: const Text('Back'),
                ),
              if (_currentStep > 0) const SizedBox(width: 12),
              TextButton(
                onPressed: profile.hasData
                    ? () {
                        setState(() {
                          _editing = false;
                        });
                      }
                    : null,
                child: const Text('Cancel'),
              ),
              const Spacer(),
              FilledButton(
                onPressed: _saving ? null : (_currentStep == 4 ? _saveProfile : _goNext),
                child: Text(_currentStep == 4 ? (_saving ? 'Saving...' : 'Save Profile') : 'Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _basicStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Basic Information'),
        TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Full Name *')),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: TextField(controller: _ageController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Age *'))),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _gender.isEmpty ? null : _gender,
                decoration: const InputDecoration(labelText: 'Gender *'),
                items: _genderOptions.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
                onChanged: (value) => setState(() => _gender = value ?? ''),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: TextField(controller: _heightController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Height (cm) *'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _weightController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weight (kg) *'))),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _bloodGroup.isEmpty ? null : _bloodGroup,
          decoration: const InputDecoration(labelText: 'Blood Group *'),
          items: _bloodGroups.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
          onChanged: (value) => setState(() => _bloodGroup = value ?? ''),
        ),
      ],
    );
  }

  Widget _lifestyleStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Lifestyle Details'),
        DropdownButtonFormField<String>(
          value: _smokingHabit,
          decoration: const InputDecoration(labelText: 'Smoking habit *'),
          items: _habitOptions.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
          onChanged: (value) => setState(() => _smokingHabit = value ?? _habitOptions.first),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _alcoholHabit,
          decoration: const InputDecoration(labelText: 'Alcohol consumption *'),
          items: _habitOptions.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
          onChanged: (value) => setState(() => _alcoholHabit = value ?? _habitOptions.first),
        ),
      ],
    );
  }

  Widget _medicalStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Medical History'),
        const Text('Existing conditions *', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in _conditions)
              FilterChip(
                label: Text(item),
                selected: _existingConditions.contains(item),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      if (item == 'None') {
                        _existingConditions
                          ..clear()
                          ..add('None');
                        _otherConditionController.clear();
                      } else {
                        _existingConditions.remove('None');
                        _existingConditions.add(item);
                      }
                    } else {
                      _existingConditions.remove(item);
                    }
                  });
                },
              ),
          ],
        ),
        if (_existingConditions.contains('Other') && !_existingConditions.contains('None')) ...[
          const SizedBox(height: 12),
          TextField(controller: _otherConditionController, decoration: const InputDecoration(labelText: 'Other condition (optional)')),
        ],
        const SizedBox(height: 12),
        TextField(controller: _allergiesController, decoration: const InputDecoration(labelText: 'Allergies (optional)')),
        const SizedBox(height: 12),
        TextField(
          controller: _medicationsController,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Current medications (optional)',
            helperText: 'Enter one medication per line',
          ),
        ),
      ],
    );
  }

  Widget _familyHistoryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Family Medical History'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in _familyConditions)
              FilterChip(
                label: Text(item),
                selected: item == 'None' ? _familyHistoryNone : _selectedFamilyConditions.contains(item),
                onSelected: (selected) {
                  setState(() {
                    if (item == 'None') {
                      _familyHistoryNone = selected;
                      if (selected) {
                        _selectedFamilyConditions.clear();
                        for (final controller in _familyControllers.values) {
                          controller.clear();
                        }
                      }
                    } else {
                      _familyHistoryNone = false;
                      if (selected) {
                        _selectedFamilyConditions.add(item);
                      } else {
                        _selectedFamilyConditions.remove(item);
                        _familyControllers[item]?.clear();
                      }
                    }
                  });
                },
              ),
          ],
        ),
        if (!_familyHistoryNone) ...[
          const SizedBox(height: 12),
          for (final item in _selectedFamilyConditions) ...[
            TextField(
              controller: _familyControllers.putIfAbsent(item, () => TextEditingController()),
              minLines: 2,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: '$item details',
                helperText: 'Describe the family member and condition details, e.g. Father - heart disease',
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  Widget _goalsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Health Goals'),
        const Text('Select one or more goals *', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final goal in _goals)
              FilterChip(
                label: Text(goal),
                selected: _healthGoals.contains(goal),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _healthGoals.add(goal);
                      _goalCurrentControllers.putIfAbsent(goal, () => TextEditingController());
                      _goalTargetControllers.putIfAbsent(goal, () => TextEditingController());
                    } else {
                      _healthGoals.remove(goal);
                    }
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _customGoalController,
          decoration: InputDecoration(
            labelText: 'Custom goal (optional)',
            suffixIcon: IconButton(
              onPressed: () {
                final customGoal = _customGoalController.text.trim();
                if (customGoal.isEmpty) return;
                setState(() {
                  _healthGoals.add(customGoal);
                  _goalCurrentControllers.putIfAbsent(customGoal, () => TextEditingController());
                  _goalTargetControllers.putIfAbsent(customGoal, () => TextEditingController());
                  _customGoalController.clear();
                });
              },
              icon: const Icon(Icons.add),
            ),
          ),
        ),
        if (_healthGoals.isNotEmpty) ...[
          const SizedBox(height: 14),
          for (final goal in _healthGoals) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FBF8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.sage200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(goal, style: const TextStyle(fontWeight: FontWeight.w700))),
                      if (!_goals.contains(goal))
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _healthGoals.remove(goal);
                              _goalCurrentControllers.remove(goal)?.dispose();
                              _goalTargetControllers.remove(goal)?.dispose();
                            });
                          },
                          child: const Text('Remove'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _goalCurrentControllers.putIfAbsent(goal, () => TextEditingController()),
                    decoration: const InputDecoration(
                      labelText: 'Current state (optional)',
                      helperText: 'Example: Sleeping 5.5 hours, 82 kg, walking 4,000 steps',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _goalTargetControllers.putIfAbsent(goal, () => TextEditingController()),
                    decoration: const InputDecoration(
                      labelText: 'Target (optional)',
                      helperText: 'Example: Sleep 7 hours, reach 75 kg, walk 8,000 steps',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _stepTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
    );
  }

  void _openStep(int step) {
    setState(() {
      _currentStep = step;
      _editing = true;
    });
  }

  void _populateFromProfile(HealthProfileData profile, {required String fallbackName}) {
    _nameController.text = profile.fullName.isEmpty ? fallbackName : profile.fullName;
    _ageController.text = profile.age?.toString() ?? '';
    _heightController.text = profile.heightCm?.toStringAsFixed(0) ?? '';
    _weightController.text = profile.weightKg?.toStringAsFixed(0) ?? '';
    _allergiesController.text = profile.allergies;
    _medicationsController.text = profile.medications.join('\n');
    _otherConditionController.text = profile.otherCondition;
    _gender = profile.gender;
    _bloodGroup = profile.bloodGroup;
    _smokingHabit = profile.smokingHabit;
    _alcoholHabit = profile.alcoholConsumption;
    _existingConditions
      ..clear()
      ..addAll(profile.existingConditions);
    _selectedFamilyConditions
      ..clear()
      ..addAll(profile.familyHistory.map((item) => item.condition));
    for (final controller in _familyControllers.values) {
      controller.clear();
    }
    for (final item in profile.familyHistory) {
      _familyControllers[item.condition]?.text = item.relationship;
    }
    _familyHistoryNone = profile.familyHistoryNone;
    _healthGoals
      ..clear()
      ..addAll(profile.healthGoals.map((goal) => goal.name));
    _customGoalController.clear();
    for (final controller in _goalCurrentControllers.values) {
      controller.dispose();
    }
    for (final controller in _goalTargetControllers.values) {
      controller.dispose();
    }
    _goalCurrentControllers.clear();
    _goalTargetControllers.clear();
    for (final goal in profile.healthGoals) {
      _goalCurrentControllers[goal.name] = TextEditingController(text: goal.currentState);
      _goalTargetControllers[goal.name] = TextEditingController(text: goal.target);
    }
  }

  void _goNext() {
    final error = _validateStep(_currentStep);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    setState(() => _currentStep++);
  }

  Future<void> _saveProfile() async {
    final error = _validateStep(_currentStep);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    setState(() => _saving = true);
    final existingProfile = ref.read(profileProvider).profile;
    final familyHistory = _familyHistoryNone
        ? const <FamilyHistoryEntry>[]
        : _selectedFamilyConditions
            .map((condition) => FamilyHistoryEntry(
                  condition: condition,
                  relationship: _familyControllers[condition]?.text.trim() ?? '',
                ))
            .where((item) => item.relationship.isNotEmpty)
            .toList();
    final medications = _medicationsController.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    await ref.read(profileProvider.notifier).saveProfile(
          HealthProfileData(
            fullName: _nameController.text.trim(),
            age: int.tryParse(_ageController.text.trim()),
            gender: _gender,
            heightCm: double.tryParse(_heightController.text.trim()),
            weightKg: double.tryParse(_weightController.text.trim()),
            bloodGroup: _bloodGroup,
            smokingHabit: _smokingHabit,
            alcoholConsumption: _alcoholHabit,
            existingConditions: _existingConditions.toList(),
            otherCondition: _otherConditionController.text.trim(),
            allergies: _allergiesController.text.trim(),
            medications: medications,
            familyHistory: familyHistory,
            familyHistoryNone: _familyHistoryNone,
            includeHealthRecordsForAi: existingProfile.includeHealthRecordsForAi,
            includeActivityTrackingForAi: existingProfile.includeActivityTrackingForAi,
            includeSleepMetrics: existingProfile.includeSleepMetrics,
            includeWaterTracking: existingProfile.includeWaterTracking,
            includeStepTracking: existingProfile.includeStepTracking,
            healthGoals: _healthGoals
                .map(
                  (goal) => HealthGoalEntry(
                    name: goal,
                    currentState: _goalCurrentControllers[goal]?.text.trim() ?? '',
                    target: _goalTargetControllers[goal]?.text.trim() ?? '',
                  ),
                )
                .toList(),
          ),
        );

    if (!mounted) return;
    setState(() {
      _saving = false;
      _editing = false;
      _currentStep = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully.')),
    );
  }

  String? _validateStep(int step) {
    if (step == 0) {
      final age = int.tryParse(_ageController.text.trim());
      final height = double.tryParse(_heightController.text.trim());
      final weight = double.tryParse(_weightController.text.trim());
      if (_nameController.text.trim().isEmpty) return 'Full name is required.';
      if (age == null || age <= 0 || age > 120) return 'Enter a valid age above 0.';
      if (_gender.isEmpty) return 'Select a gender.';
      if (height == null || height < 50 || height > 260) return 'Enter a reasonable height in cm.';
      if (weight == null || weight < 10 || weight > 400) return 'Enter a reasonable weight in kg.';
      if (_bloodGroup.isEmpty) return 'Select a blood group.';
    }
    if (step == 2 && _existingConditions.isEmpty) {
      return 'Select at least one condition or choose Other if needed.';
    }
    if (step == 3 && !_familyHistoryNone) {
      for (final condition in _selectedFamilyConditions) {
        if ((_familyControllers[condition]?.text.trim().isEmpty ?? true)) {
          return 'Specify the relationship for each selected family history condition.';
        }
      }
    }
    if (step == 4 && _healthGoals.isEmpty) {
      return 'Select at least one health goal.';
    }
    return null;
  }
}
