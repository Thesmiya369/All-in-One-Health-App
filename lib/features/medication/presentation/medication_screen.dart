
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/storage/hive_service.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../services/health_alerts_service.dart';
import '../../../services/notifications_service.dart';

class MedicationScreen extends ConsumerStatefulWidget {
  const MedicationScreen({super.key});

  @override
  ConsumerState<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends ConsumerState<MedicationScreen> {
  static const String _medicationKey = 'medication_items';
  static const String _appointmentKey = 'appointment_items';
  static const String _vaccinationKey = 'vaccination_items';
  static const List<String> _appointmentTypes = <String>[
    'Doctor Visit',
    'Physiotherapy',
    'Lab Test',
    'Dental Checkup',
    'Eye Checkup',
    'Vaccination Visit',
    'Counselling',
    'Nutrition Consultation',
    'Scan / Imaging',
    'Follow-up',
    'Other',
  ];

  final List<MedicationItem> _medications = [];
  final List<AppointmentItem> _appointments = [];
  final List<VaccinationItem> _vaccinations = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    final medsRaw = box.get(_medicationKey, defaultValue: <dynamic>[]);
    final appointmentsRaw = box.get(_appointmentKey, defaultValue: <dynamic>[]);
    final vaccinesRaw = box.get(_vaccinationKey, defaultValue: <dynamic>[]);

    final meds = (medsRaw as List)
        .map((e) => MedicationItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final appointments = (appointmentsRaw as List)
        .map((e) => AppointmentItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final vaccines = (vaccinesRaw as List)
        .map((e) => VaccinationItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    appointments.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    vaccines.sort((a, b) => a.dateTime.compareTo(b.dateTime));

    if (!mounted) return;
    setState(() {
      _medications
        ..clear()
        ..addAll(meds);
      _appointments
        ..clear()
        ..addAll(appointments);
      _vaccinations
        ..clear()
        ..addAll(vaccines);
      _loading = false;
    });

    await _rescheduleAll();
  }

  Future<void> _saveAll() async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    await box.put(_medicationKey, _medications.map((e) => e.toMap()).toList());
    await box.put(_appointmentKey, _appointments.map((e) => e.toMap()).toList());
    await box.put(_vaccinationKey, _vaccinations.map((e) => e.toMap()).toList());
  }

  Future<void> _rescheduleAll() async {
    final notifier = ref.read(notificationsProvider);

    for (final med in _medications) {
      await notifier.scheduleMedicationReminder(
        id: med.notificationId,
        medicationName: med.name,
        dosage: med.dosage,
        frequency: med.frequency,
        time: med.time,
      );
    }

    for (final appt in _appointments) {
      await notifier.scheduleOneTimeReminder(
        id: appt.notificationId,
        title: '${appt.type} Reminder',
        body: '${appt.title} at ${DateFormat('hh:mm a').format(appt.dateTime)}',
        dateTime: appt.dateTime,
        channelId: 'appointment_reminders',
        channelName: 'Appointment Reminders',
      );
    }

    for (final vaccine in _vaccinations) {
      await notifier.scheduleOneTimeReminder(
        id: vaccine.notificationId,
        title: 'Vaccination Reminder',
        body: '${vaccine.name} at ${DateFormat('hh:mm a').format(vaccine.dateTime)}',
        dateTime: vaccine.dateTime,
        channelId: 'vaccination_reminders',
        channelName: 'Vaccination Reminders',
      );
    }
  }

  DateTime _nextDateForTime(TimeOfDay time) {
    final now = DateTime.now();
    var next = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    if (next.isBefore(now)) {
      next = next.add(const Duration(days: 1));
    }
    return next;
  }

  Future<void> _addMedication(MedicationItem med) async {
    setState(() => _medications.add(med));
    await _saveAll();

    await ref.read(notificationsProvider).scheduleMedicationReminder(
          id: med.notificationId,
          medicationName: med.name,
          dosage: med.dosage,
          frequency: med.frequency,
          time: med.time,
        );

    await ref.read(healthAlertsControllerProvider.notifier).addAlert(
          HealthAlertItem(
            id: 'med-${med.id}',
            title: 'Medication Scheduled',
            message: '${med.name} | ${med.dosage} | ${med.time.format(context)}',
            scheduledAt: _nextDateForTime(med.time),
            type: HealthAlertType.medication,
            severity: HealthAlertSeverity.info,
          ),
        );
  }

  Future<void> _updateMedication(MedicationItem med) async {
    final index = _medications.indexWhere((m) => m.id == med.id);
    if (index == -1) return;
    setState(() => _medications[index] = med);
    await _saveAll();
    await ref.read(notificationsProvider).cancelMedicationReminder(med.notificationId);
    await ref.read(notificationsProvider).scheduleMedicationReminder(
          id: med.notificationId,
          medicationName: med.name,
          dosage: med.dosage,
          frequency: med.frequency,
          time: med.time,
        );
  }

  Future<void> _addAppointment(AppointmentItem item) async {
    setState(() {
      _appointments.add(item);
      _appointments.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
    await _saveAll();

    await ref.read(notificationsProvider).scheduleOneTimeReminder(
          id: item.notificationId,
          title: '${item.type} Reminder',
          body: '${item.title} at ${DateFormat('hh:mm a').format(item.dateTime)}',
          dateTime: item.dateTime,
          channelId: 'appointment_reminders',
          channelName: 'Appointment Reminders',
        );

    await ref.read(healthAlertsControllerProvider.notifier).addAlert(
          HealthAlertItem(
            id: 'appt-${item.id}',
            title: '${item.type} Scheduled',
            message: '${item.title} on ${DateFormat('dd MMM yyyy, hh:mm a').format(item.dateTime)}',
            scheduledAt: item.dateTime,
            type: HealthAlertType.appointment,
            severity: HealthAlertSeverity.warning,
          ),
        );
  }

  Future<void> _updateAppointment(AppointmentItem item) async {
    final index = _appointments.indexWhere((m) => m.id == item.id);
    if (index == -1) return;
    setState(() {
      _appointments[index] = item;
      _appointments.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
    await _saveAll();
    await ref.read(notificationsProvider).cancelMedicationReminder(item.notificationId);
    await ref.read(notificationsProvider).scheduleOneTimeReminder(
          id: item.notificationId,
          title: '${item.type} Reminder',
          body: '${item.title} at ${DateFormat('hh:mm a').format(item.dateTime)}',
          dateTime: item.dateTime,
          channelId: 'appointment_reminders',
          channelName: 'Appointment Reminders',
        );
  }

  Future<void> _addVaccination(VaccinationItem item) async {
    setState(() {
      _vaccinations.add(item);
      _vaccinations.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
    await _saveAll();

    await ref.read(notificationsProvider).scheduleOneTimeReminder(
          id: item.notificationId,
          title: 'Vaccination Reminder',
          body: '${item.name} on ${DateFormat('dd MMM, hh:mm a').format(item.dateTime)}',
          dateTime: item.dateTime,
          channelId: 'vaccination_reminders',
          channelName: 'Vaccination Reminders',
        );

    await ref.read(healthAlertsControllerProvider.notifier).addAlert(
          HealthAlertItem(
            id: 'vax-${item.id}',
            title: 'Vaccination Scheduled',
            message: '${item.name} on ${DateFormat('dd MMM yyyy, hh:mm a').format(item.dateTime)}',
            scheduledAt: item.dateTime,
            type: HealthAlertType.vaccination,
            severity: HealthAlertSeverity.success,
          ),
        );
  }

  Future<void> _updateVaccination(VaccinationItem item) async {
    final index = _vaccinations.indexWhere((m) => m.id == item.id);
    if (index == -1) return;
    setState(() {
      _vaccinations[index] = item;
      _vaccinations.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
    await _saveAll();
    await ref.read(notificationsProvider).cancelMedicationReminder(item.notificationId);
    await ref.read(notificationsProvider).scheduleOneTimeReminder(
          id: item.notificationId,
          title: 'Vaccination Reminder',
          body: '${item.name} on ${DateFormat('dd MMM, hh:mm a').format(item.dateTime)}',
          dateTime: item.dateTime,
          channelId: 'vaccination_reminders',
          channelName: 'Vaccination Reminders',
        );
  }

  Future<void> _setMedicationTaken(MedicationItem med, bool isTaken) async {
    final index = _medications.indexWhere((m) => m.id == med.id);
    if (index == -1) return;
    setState(() => _medications[index] = med.copyWith(isTaken: isTaken));
    await _saveAll();
  }

  Future<void> _setAppointmentDone(AppointmentItem item, bool done) async {
    final index = _appointments.indexWhere((m) => m.id == item.id);
    if (index == -1) return;
    setState(() => _appointments[index] = item.copyWith(isDone: done));
    await _saveAll();
  }

  Future<void> _setVaccinationTaken(VaccinationItem item, bool isTaken) async {
    final index = _vaccinations.indexWhere((m) => m.id == item.id);
    if (index == -1) return;
    setState(() => _vaccinations[index] = item.copyWith(isTaken: isTaken));
    await _saveAll();
  }

  Future<void> _deleteMedication(MedicationItem med) async {
    setState(() => _medications.removeWhere((m) => m.id == med.id));
    await _saveAll();
    await ref.read(notificationsProvider).cancelMedicationReminder(med.notificationId);
  }

  Future<void> _deleteAppointment(AppointmentItem item) async {
    setState(() => _appointments.removeWhere((m) => m.id == item.id));
    await _saveAll();
    await ref.read(notificationsProvider).cancelMedicationReminder(item.notificationId);
  }

  Future<void> _deleteVaccination(VaccinationItem item) async {
    setState(() => _vaccinations.removeWhere((m) => m.id == item.id));
    await _saveAll();
    await ref.read(notificationsProvider).cancelMedicationReminder(item.notificationId);
  }

  Future<void> _showMedicationDialog({MedicationItem? existing}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final dosageController = TextEditingController(text: existing?.dosage ?? '');
    final frequencyController = TextEditingController(text: existing?.frequency ?? 'Once daily');
    TimeOfDay selectedTime = existing?.time ?? const TimeOfDay(hour: 8, minute: 0);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            Future<void> scanBarcode() async {
              final code = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => const _BarcodeScannerPage()),
              );
              if (code == null || code.trim().isEmpty) return;
              _applyBarcodeSuggestion(
                code.trim(),
                nameController: nameController,
                dosageController: dosageController,
                frequencyController: frequencyController,
              );
              setSheetState(() {});
            }

            Future<void> scanPrescriptionPhoto() async {
              final picker = ImagePicker();
              final file = await picker.pickImage(source: ImageSource.camera);
              if (file == null) return;

              final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
              final inputImage = InputImage.fromFilePath(file.path);
              final result = await recognizer.processImage(inputImage);
              await recognizer.close();

              _applyTextRecognitionSuggestion(
                result.text,
                nameController: nameController,
                dosageController: dosageController,
                frequencyController: frequencyController,
              );
              setSheetState(() {});
            }

            return _BottomSheetScaffold(
              title: existing == null ? 'Add Medication' : 'Edit Medication',
              child: Column(
                children: [
                  TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Medication Name', prefixIcon: Icon(Icons.medication_outlined))),
                  const SizedBox(height: 10),
                  TextField(controller: dosageController, decoration: const InputDecoration(labelText: 'Dosage', prefixIcon: Icon(Icons.scale_outlined))),
                  const SizedBox(height: 10),
                  TextField(controller: frequencyController, decoration: const InputDecoration(labelText: 'Frequency', prefixIcon: Icon(Icons.repeat))),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(context: context, initialTime: selectedTime);
                      if (picked != null) setSheetState(() => selectedTime = picked);
                    },
                    icon: const Icon(Icons.schedule),
                    label: Text('Time: ${selectedTime.format(context)}'),
                  ),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    OutlinedButton.icon(onPressed: scanBarcode, icon: const Icon(Icons.qr_code_scanner), label: const Text('Scan Barcode')),
                    OutlinedButton.icon(onPressed: scanPrescriptionPhoto, icon: const Icon(Icons.camera_alt_outlined), label: const Text('Scan Photo')),
                  ]),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        final dosage = dosageController.text.trim();
                        final frequency = frequencyController.text.trim();
                        if (name.isEmpty || dosage.isEmpty || frequency.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all medication fields.')));
                          return;
                        }
                        final item = MedicationItem(
                          id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                          name: name,
                          dosage: dosage,
                          frequency: frequency,
                          hour: selectedTime.hour,
                          minute: selectedTime.minute,
                          isTaken: existing?.isTaken ?? false,
                        );
                        if (existing == null) {
                          await _addMedication(item);
                        } else {
                          await _updateMedication(item);
                        }
                        if (mounted) Navigator.of(context).pop();
                      },
                      child: Text(existing == null ? 'Add Medication' : 'Save Changes'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showAppointmentDialog({AppointmentItem? existing}) async {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final customTypeController = TextEditingController();
    String type = existing?.type ?? 'Doctor Visit';
    DateTime date = existing?.dateTime ?? DateTime.now().add(const Duration(days: 1));
    TimeOfDay time = existing == null
        ? const TimeOfDay(hour: 10, minute: 0)
        : TimeOfDay(hour: existing.dateTime.hour, minute: existing.dateTime.minute);
    if (!_appointmentTypes.contains(type)) {
      customTypeController.text = type;
      type = 'Other';
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return _BottomSheetScaffold(
              title: existing == null ? 'Add Appointment' : 'Edit Appointment',
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    items: _appointmentTypes
                        .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                        .toList(),
                    onChanged: (value) => setSheetState(() => type = value ?? type),
                    decoration: const InputDecoration(labelText: 'Type', prefixIcon: Icon(Icons.medical_services_outlined)),
                  ),
                  if (type == 'Other') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: customTypeController,
                      decoration: const InputDecoration(
                        labelText: 'Custom appointment type',
                        prefixIcon: Icon(Icons.edit_calendar_outlined),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Details', prefixIcon: Icon(Icons.edit_note_outlined))),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 3650)));
                      if (picked != null) setSheetState(() => date = picked);
                    },
                    icon: const Icon(Icons.date_range_outlined),
                    label: Text('Date: ${DateFormat('dd MMM yyyy').format(date)}'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(context: context, initialTime: time);
                      if (picked != null) setSheetState(() => time = picked);
                    },
                    icon: const Icon(Icons.schedule),
                    label: Text('Time: ${time.format(context)}'),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final effectiveType = type == 'Other' && customTypeController.text.trim().isNotEmpty
                            ? customTypeController.text.trim()
                            : type;
                        final title = titleController.text.trim().isEmpty ? effectiveType : titleController.text.trim();
                        final dateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                        final item = AppointmentItem(
                          id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                          type: effectiveType,
                          title: title,
                          dateTime: dateTime,
                          isDone: existing?.isDone ?? false,
                        );
                        if (existing == null) {
                          await _addAppointment(item);
                        } else {
                          await _updateAppointment(item);
                        }
                        if (mounted) Navigator.of(context).pop();
                      },
                      child: Text(existing == null ? 'Add Appointment' : 'Save Changes'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showVaccinationDialog({VaccinationItem? existing}) async {
    final ageController = TextEditingController(text: existing?.age.toString() ?? '');
    final nameController = TextEditingController(text: existing?.name ?? '');
    final historyController = TextEditingController(text: existing?.history ?? '');
    DateTime date = existing?.dateTime ?? DateTime.now().add(const Duration(days: 7));
    TimeOfDay time = existing == null
        ? const TimeOfDay(hour: 9, minute: 0)
        : TimeOfDay(hour: existing.dateTime.hour, minute: existing.dateTime.minute);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final age = int.tryParse(ageController.text.trim());
            final suggestions = _suggestVaccinesForAge(age);

            return _BottomSheetScaffold(
              title: existing == null ? 'Add Vaccination' : 'Edit Vaccination',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(controller: ageController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Age (years)', prefixIcon: Icon(Icons.child_friendly_outlined)), onChanged: (_) => setSheetState(() {})),
                const SizedBox(height: 10),
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Vaccine Name', prefixIcon: Icon(Icons.vaccines_outlined))),
                const SizedBox(height: 10),
                TextField(controller: historyController, maxLines: 2, decoration: const InputDecoration(labelText: 'Vaccination history notes', prefixIcon: Icon(Icons.history_outlined))),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 3650)));
                    if (picked != null) setSheetState(() => date = picked);
                  },
                  icon: const Icon(Icons.date_range_outlined),
                  label: Text('Date: ${DateFormat('dd MMM yyyy').format(date)}'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(context: context, initialTime: time);
                    if (picked != null) setSheetState(() => time = picked);
                  },
                  icon: const Icon(Icons.schedule),
                  label: Text('Time: ${time.format(context)}'),
                ),
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Suggested upcoming vaccines (national schedule):', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 8, children: [for (final s in suggestions) Chip(label: Text(s))]),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final ageValue = int.tryParse(ageController.text.trim());
                      final vaccine = nameController.text.trim();
                      if (ageValue == null || vaccine.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter age and vaccine name.')));
                        return;
                      }
                      final dateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                      final item = VaccinationItem(
                        id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                        age: ageValue,
                        name: vaccine,
                        history: historyController.text.trim(),
                        dateTime: dateTime,
                        isTaken: existing?.isTaken ?? false,
                      );
                      if (existing == null) {
                        await _addVaccination(item);
                      } else {
                        await _updateVaccination(item);
                      }
                      if (mounted) Navigator.of(context).pop();
                    },
                    child: Text(existing == null ? 'Add Vaccination' : 'Save Changes'),
                  ),
                ),
              ]),
            );
          },
        );
      },
    );
  }

  List<String> _suggestVaccinesForAge(int? ageYears) {
    if (ageYears == null || ageYears < 0 || ageYears > 18) return const [];
    if (ageYears <= 1) return const ['Pentavalent', 'Rotavirus', 'PCV', 'IPV'];
    if (ageYears <= 5) return const ['DPT Booster', 'MR Booster', 'OPV Booster'];
    if (ageYears <= 10) return const ['Td Booster'];
    return const ['HPV', 'Td Booster'];
  }

  void _applyBarcodeSuggestion(
    String code, {
    required TextEditingController nameController,
    required TextEditingController dosageController,
    required TextEditingController frequencyController,
  }) {
    final known = <String, Map<String, String>>{
      '8901030895486': {'name': 'Paracetamol', 'dosage': '500mg', 'frequency': 'Twice daily'},
      '0123456789012': {'name': 'Vitamin D3', 'dosage': '1 tablet', 'frequency': 'Once daily'},
    };
    final suggestion = known[code] ?? {'name': 'Scanned Rx ($code)', 'dosage': '1 tablet', 'frequency': 'Once daily'};
    nameController.text = suggestion['name']!;
    dosageController.text = suggestion['dosage']!;
    frequencyController.text = suggestion['frequency']!;
  }

  void _applyTextRecognitionSuggestion(
    String text, {
    required TextEditingController nameController,
    required TextEditingController dosageController,
    required TextEditingController frequencyController,
  }) {
    final lines = text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (lines.isNotEmpty && nameController.text.trim().isEmpty) {
      nameController.text = lines.first;
    }
    final dosageMatch = RegExp(r'(\d+\s?(mg|ml)|\d+\s?(tablet|tab|capsule|cap))', caseSensitive: false).firstMatch(text);
    final frequencyMatch = RegExp(r'(once daily|twice daily|thrice daily|every \d+ hours|every morning|every night)', caseSensitive: false).firstMatch(text);
    if (dosageMatch != null) dosageController.text = dosageMatch.group(0)!.trim();
    if (frequencyMatch != null) {
      final value = frequencyMatch.group(0)!;
      frequencyController.text = value[0].toUpperCase() + value.substring(1).toLowerCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHeader(title: 'Medication, Appointments & Vaccinations', subtitle: 'Manage schedules, reminders, and intake status.'),
        const SizedBox(height: 12),
        if (_loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
        if (!_loading) ...[
          _buildMedicationSection(),
          const SizedBox(height: 16),
          _buildAppointmentSection(),
          const SizedBox(height: 16),
          _buildVaccinationSection(),
        ],
      ]),
    );
  }

  Widget _buildMedicationSection() {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Medications', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Spacer(),
          FilledButton.icon(onPressed: () => _showMedicationDialog(), icon: const Icon(Icons.add), label: const Text('Add')),
        ]),
        const SizedBox(height: 12),
        if (_medications.isEmpty) const Text('No medications yet. Use Add to create one.'),
        for (final med in _medications) ...[
          _MedicationTile(
            medication: med,
            onMarkTaken: () => _setMedicationTaken(med, true),
            onMarkUntaken: () => _setMedicationTaken(med, false),
            onEdit: () => _showMedicationDialog(existing: med),
            onDelete: () => _deleteMedication(med),
          ),
          const SizedBox(height: 10),
        ],
      ]),
    );
  }

  Widget _buildAppointmentSection() {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Appointments', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Spacer(),
          FilledButton.icon(onPressed: () => _showAppointmentDialog(), icon: const Icon(Icons.add), label: const Text('Add')),
        ]),
        const SizedBox(height: 12),
        if (_appointments.isEmpty) const Text('No appointments yet. Add doctor visits, lab tests, scans, therapy sessions, follow-ups, or your own custom appointments.'),
        for (final item in _appointments) ...[
          _AppointmentTile(
            item: item,
            onMarkDone: () => _setAppointmentDone(item, true),
            onMarkPending: () => _setAppointmentDone(item, false),
            onEdit: () => _showAppointmentDialog(existing: item),
            onDelete: () => _deleteAppointment(item),
          ),
          const SizedBox(height: 10),
        ],
      ]),
    );
  }

  Widget _buildVaccinationSection() {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Vaccinations', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Spacer(),
          FilledButton.icon(onPressed: () => _showVaccinationDialog(), icon: const Icon(Icons.add), label: const Text('Add')),
        ]),
        const SizedBox(height: 12),
        if (_vaccinations.isEmpty) const Text('No vaccinations added. Add age and vaccination history manually to get reminders.'),
        for (final item in _vaccinations) ...[
          _VaccinationTile(
            item: item,
            onMarkTaken: () => _setVaccinationTaken(item, true),
            onMarkUntaken: () => _setVaccinationTaken(item, false),
            onEdit: () => _showVaccinationDialog(existing: item),
            onDelete: () => _deleteVaccination(item),
          ),
          const SizedBox(height: 10),
        ],
      ]),
    );
  }
}

class _BottomSheetScaffold extends StatelessWidget {
  const _BottomSheetScaffold({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ]),
      ),
    );
  }
}

class _MedicationTile extends StatelessWidget {
  const _MedicationTile({
    required this.medication,
    required this.onMarkTaken,
    required this.onMarkUntaken,
    required this.onEdit,
    required this.onDelete,
  });
  final MedicationItem medication;
  final VoidCallback onMarkTaken;
  final VoidCallback onMarkUntaken;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    return _BaseTile(
      icon: medication.isTaken ? Icons.check_circle : Icons.medication_outlined,
      iconColor: medication.isTaken ? AppColors.emerald500 : AppColors.sage600,
      title: medication.name,
      subtitle: '${medication.dosage} | ${medication.frequency} | ${medication.time.format(context)}',
      checked: medication.isTaken,
      checkedLabel: 'Taken',
      uncheckedLabel: 'Untaken',
      onChecked: onMarkTaken,
      onUnchecked: onMarkUntaken,
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  const _AppointmentTile({
    required this.item,
    required this.onMarkDone,
    required this.onMarkPending,
    required this.onEdit,
    required this.onDelete,
  });
  final AppointmentItem item;
  final VoidCallback onMarkDone;
  final VoidCallback onMarkPending;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    return _BaseTile(
      icon: item.isDone ? Icons.event_available : Icons.calendar_today,
      iconColor: item.isDone ? AppColors.emerald500 : AppColors.sage600,
      title: '${item.type}: ${item.title}',
      subtitle: DateFormat('dd MMM yyyy, hh:mm a').format(item.dateTime),
      checked: item.isDone,
      checkedLabel: 'Done',
      uncheckedLabel: 'Pending',
      onChecked: onMarkDone,
      onUnchecked: onMarkPending,
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

class _VaccinationTile extends StatelessWidget {
  const _VaccinationTile({
    required this.item,
    required this.onMarkTaken,
    required this.onMarkUntaken,
    required this.onEdit,
    required this.onDelete,
  });
  final VaccinationItem item;
  final VoidCallback onMarkTaken;
  final VoidCallback onMarkUntaken;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final history = item.history.trim().isEmpty ? 'No history note' : item.history.trim();
    return _BaseTile(
      icon: item.isTaken ? Icons.verified : Icons.vaccines_outlined,
      iconColor: item.isTaken ? AppColors.emerald500 : AppColors.sage600,
      title: '${item.name} (Age ${item.age})',
      subtitle: '${DateFormat('dd MMM yyyy, hh:mm a').format(item.dateTime)} | $history',
      checked: item.isTaken,
      checkedLabel: 'Taken',
      uncheckedLabel: 'Untaken',
      onChecked: onMarkTaken,
      onUnchecked: onMarkUntaken,
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

class _BaseTile extends StatelessWidget {
  const _BaseTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.checked,
    required this.checkedLabel,
    required this.uncheckedLabel,
    required this.onChecked,
    required this.onUnchecked,
    required this.onEdit,
    required this.onDelete,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool checked;
  final String checkedLabel;
  final String uncheckedLabel;
  final VoidCallback onChecked;
  final VoidCallback onUnchecked;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.sage200)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: iconColor),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w700, decoration: checked ? TextDecoration.lineThrough : null))),
          IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined, color: AppColors.sage700)),
          IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline, color: AppColors.danger)),
        ]),
        const SizedBox(height: 6),
        Text(subtitle, style: const TextStyle(color: AppColors.sage700, fontSize: 12)),
        const SizedBox(height: 8),
        Row(children: [
          Checkbox(value: checked, onChanged: (_) => onChecked()),
          Text(checkedLabel),
          const SizedBox(width: 16),
          Checkbox(value: !checked, onChanged: (_) => onUnchecked()),
          Text(uncheckedLabel),
        ]),
      ]),
    );
  }
}

class MedicationItem {
  const MedicationItem({required this.id, required this.name, required this.dosage, required this.frequency, required this.hour, required this.minute, required this.isTaken});
  final String id;
  final String name;
  final String dosage;
  final String frequency;
  final int hour;
  final int minute;
  final bool isTaken;
  TimeOfDay get time => TimeOfDay(hour: hour, minute: minute);
  int get notificationId => id.hashCode & 0x7fffffff;

  MedicationItem copyWith({bool? isTaken}) => MedicationItem(
        id: id,
        name: name,
        dosage: dosage,
        frequency: frequency,
        hour: hour,
        minute: minute,
        isTaken: isTaken ?? this.isTaken,
      );

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'dosage': dosage, 'frequency': frequency, 'hour': hour, 'minute': minute, 'isTaken': isTaken};

  factory MedicationItem.fromMap(Map<String, dynamic> map) => MedicationItem(
        id: (map['id'] ?? '').toString(),
        name: (map['name'] ?? '').toString(),
        dosage: (map['dosage'] ?? '').toString(),
        frequency: (map['frequency'] ?? '').toString(),
        hour: (map['hour'] ?? 8) as int,
        minute: (map['minute'] ?? 0) as int,
        isTaken: (map['isTaken'] ?? false) as bool,
      );
}

class AppointmentItem {
  const AppointmentItem({required this.id, required this.type, required this.title, required this.dateTime, required this.isDone});
  final String id;
  final String type;
  final String title;
  final DateTime dateTime;
  final bool isDone;
  int get notificationId => id.hashCode & 0x7fffffff;

  AppointmentItem copyWith({bool? isDone}) => AppointmentItem(
        id: id,
        type: type,
        title: title,
        dateTime: dateTime,
        isDone: isDone ?? this.isDone,
      );

  Map<String, dynamic> toMap() => {'id': id, 'type': type, 'title': title, 'dateTime': dateTime.toIso8601String(), 'isDone': isDone};

  factory AppointmentItem.fromMap(Map<String, dynamic> map) => AppointmentItem(
        id: (map['id'] ?? '').toString(),
        type: (map['type'] ?? '').toString(),
        title: (map['title'] ?? '').toString(),
        dateTime: DateTime.tryParse((map['dateTime'] ?? '').toString()) ?? DateTime.now(),
        isDone: (map['isDone'] ?? false) as bool,
      );
}

class VaccinationItem {
  const VaccinationItem({required this.id, required this.age, required this.name, required this.history, required this.dateTime, required this.isTaken});
  final String id;
  final int age;
  final String name;
  final String history;
  final DateTime dateTime;
  final bool isTaken;
  int get notificationId => id.hashCode & 0x7fffffff;

  VaccinationItem copyWith({bool? isTaken}) => VaccinationItem(
        id: id,
        age: age,
        name: name,
        history: history,
        dateTime: dateTime,
        isTaken: isTaken ?? this.isTaken,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'age': age,
        'name': name,
        'history': history,
        'dateTime': dateTime.toIso8601String(),
        'isTaken': isTaken,
      };

  factory VaccinationItem.fromMap(Map<String, dynamic> map) => VaccinationItem(
        id: (map['id'] ?? '').toString(),
        age: (map['age'] ?? 0) as int,
        name: (map['name'] ?? '').toString(),
        history: (map['history'] ?? '').toString(),
        dateTime: DateTime.tryParse((map['dateTime'] ?? '').toString()) ?? DateTime.now(),
        isTaken: (map['isTaken'] ?? false) as bool,
      );
}

class _BarcodeScannerPage extends StatelessWidget {
  const _BarcodeScannerPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Prescription Barcode')),
      body: MobileScanner(
        onDetect: (capture) {
          final code = capture.barcodes.isNotEmpty ? capture.barcodes.first.rawValue : null;
          if (code != null && code.trim().isNotEmpty) {
            Navigator.of(context).pop(code.trim());
          }
        },
      ),
    );
  }
}
