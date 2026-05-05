import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/storage/hive_service.dart';

class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.label,
    this.isSystem = false,
  });

  final String id;
  final String name;
  final String phone;
  final String label;
  final bool isSystem;

  EmergencyContact copyWith({
    String? id,
    String? name,
    String? phone,
    String? label,
    bool? isSystem,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      label: label ?? this.label,
      isSystem: isSystem ?? this.isSystem,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'label': label,
      'isSystem': isSystem,
    };
  }

  factory EmergencyContact.fromMap(Map<dynamic, dynamic> map) {
    return EmergencyContact(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      label: (map['label'] ?? '').toString(),
      isSystem: (map['isSystem'] ?? false) as bool,
    );
  }
}

class EmergencyContactsState {
  const EmergencyContactsState({
    this.contacts = const <EmergencyContact>[],
    this.defaultContactId,
    this.defaultMessage = '',
    this.isLoading = false,
    this.error,
  });

  final List<EmergencyContact> contacts;
  final String? defaultContactId;
  final String defaultMessage;
  final bool isLoading;
  final String? error;

  EmergencyContactsState copyWith({
    List<EmergencyContact>? contacts,
    String? defaultContactId,
    String? defaultMessage,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return EmergencyContactsState(
      contacts: contacts ?? this.contacts,
      defaultContactId: defaultContactId ?? this.defaultContactId,
      defaultMessage: defaultMessage ?? this.defaultMessage,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error,
    );
  }

  EmergencyContact? get defaultContact {
    if (contacts.isEmpty) return null;
    for (final contact in contacts) {
      if (contact.id == defaultContactId) return contact;
    }
    return contacts.first;
  }
}

class EmergencyContactsController extends StateNotifier<EmergencyContactsState> {
  EmergencyContactsController() : super(const EmergencyContactsState(isLoading: true)) {
    _load();
  }

  static const String _contactsKey = 'emergency_contacts';
  static const String _defaultKey = 'emergency_default_contact';
  static const String _defaultMessageKey = 'emergency_default_message';

  static const List<EmergencyContact> _seedContacts = <EmergencyContact>[
    EmergencyContact(
      id: 'sys-112',
      name: 'Emergency Helpline',
      phone: '112',
      label: 'National',
      isSystem: true,
    ),
    EmergencyContact(
      id: 'sys-108',
      name: 'Ambulance',
      phone: '108',
      label: 'Medical',
      isSystem: true,
    ),
    EmergencyContact(
      id: 'sys-100',
      name: 'Police',
      phone: '100',
      label: 'Safety',
      isSystem: true,
    ),
    EmergencyContact(
      id: 'sys-101',
      name: 'Fire',
      phone: '101',
      label: 'Rescue',
      isSystem: true,
    ),
  ];

  Future<void> _load() async {
    try {
      final box = await HiveService.openBox(HiveService.healthBoxName);
      final raw = box.get(_contactsKey, defaultValue: <dynamic>[]);
      final saved = (raw as List)
          .whereType<Map>()
          .map((e) => EmergencyContact.fromMap(Map<dynamic, dynamic>.from(e)))
          .toList();
      final merged = _mergeWithSystemContacts(saved);
      final savedDefault = box.get(_defaultKey) as String?;
      final savedMessage = (box.get(_defaultMessageKey) ?? '').toString();
      final defaultId = _resolveDefaultId(merged, savedDefault);

      state = state.copyWith(
        contacts: merged,
        defaultContactId: defaultId,
        defaultMessage: savedMessage,
        isLoading: false,
        clearError: true,
      );
      await _save();
    } catch (e) {
      state = state.copyWith(
        contacts: _seedContacts,
        defaultContactId: _seedContacts.first.id,
        defaultMessage: '',
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  List<EmergencyContact> _mergeWithSystemContacts(List<EmergencyContact> saved) {
    final byId = <String, EmergencyContact>{};
    for (final contact in saved) {
      byId[contact.id] = contact;
    }
    for (final system in _seedContacts) {
      byId[system.id] = system;
    }
    final merged = byId.values.toList()
      ..sort((a, b) {
        if (a.isSystem != b.isSystem) {
          return a.isSystem ? -1 : 1;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return merged;
  }

  String _resolveDefaultId(List<EmergencyContact> contacts, String? savedDefault) {
    if (savedDefault != null && contacts.any((e) => e.id == savedDefault)) {
      return savedDefault;
    }
    if (contacts.isEmpty) return '';
    return contacts.first.id;
  }

  Future<void> _save() async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    await box.put(_contactsKey, state.contacts.map((e) => e.toMap()).toList());
    await box.put(_defaultKey, state.defaultContactId ?? '');
    await box.put(_defaultMessageKey, state.defaultMessage.trim());
  }

  Future<void> addContact({
    required String name,
    required String phone,
    required String label,
  }) async {
    final contact = EmergencyContact(
      id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      phone: phone.trim(),
      label: label.trim().isEmpty ? 'Personal' : label.trim(),
      isSystem: false,
    );
    final updated = <EmergencyContact>[...state.contacts, contact];
    state = state.copyWith(
      contacts: updated,
      defaultContactId: state.defaultContactId?.isNotEmpty == true ? state.defaultContactId : contact.id,
      clearError: true,
    );
    await _save();
  }

  Future<void> updateContact({
    required String id,
    required String name,
    required String phone,
    required String label,
  }) async {
    final target = state.contacts.where((e) => e.id == id).firstOrNull;
    if (target == null || target.isSystem) return;

    final updated = state.contacts
        .map(
          (contact) => contact.id == id
              ? contact.copyWith(
                  name: name.trim(),
                  phone: phone.trim(),
                  label: label.trim().isEmpty ? 'Personal' : label.trim(),
                )
              : contact,
        )
        .toList();
    state = state.copyWith(contacts: updated, clearError: true);
    await _save();
  }

  Future<void> removeContact(String id) async {
    final target = state.contacts.where((e) => e.id == id).firstOrNull;
    if (target == null || target.isSystem) return;

    final updated = state.contacts.where((e) => e.id != id).toList();
    final nextDefault = state.defaultContactId == id
        ? (updated.isNotEmpty ? updated.first.id : null)
        : state.defaultContactId;
    state = state.copyWith(contacts: updated, defaultContactId: nextDefault, clearError: true);
    await _save();
  }

  Future<void> setDefaultContact(String id) async {
    if (!state.contacts.any((e) => e.id == id)) return;
    state = state.copyWith(defaultContactId: id, clearError: true);
    await _save();
  }

  Future<void> setDefaultMessage(String message) async {
    state = state.copyWith(defaultMessage: message.trim(), clearError: true);
    await _save();
  }

  Future<bool> callContact(EmergencyContact contact) async {
    final uri = Uri(scheme: 'tel', path: contact.phone);
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> sendSmsToContact(EmergencyContact contact, {required String message}) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri(
      scheme: 'sms',
      path: contact.phone,
      queryParameters: <String, String>{
        'body': trimmed,
      },
    );
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> callDefaultContact() async {
    final contact = state.defaultContact;
    if (contact == null) return false;
    return callContact(contact);
  }

  Future<EmergencyTriggerResult> triggerDefaultEmergency() async {
    final contact = state.defaultContact;
    if (contact == null) {
      return const EmergencyTriggerResult(
        callPlaced: false,
        smsSent: false,
        reason: 'No default contact configured.',
      );
    }
    final hasMessage = state.defaultMessage.trim().isNotEmpty;
    final sms = hasMessage ? await sendSmsToContact(contact, message: state.defaultMessage) : false;
    final call = await callContact(contact);
    return EmergencyTriggerResult(
      callPlaced: call,
      smsSent: sms,
      reason: call ? null : 'Unable to place call on this device.',
    );
  }
}

final emergencyContactsProvider =
    StateNotifierProvider<EmergencyContactsController, EmergencyContactsState>(
  (ref) => EmergencyContactsController(),
);

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

class EmergencyTriggerResult {
  const EmergencyTriggerResult({
    required this.callPlaced,
    required this.smsSent,
    this.reason,
  });

  final bool callPlaced;
  final bool smsSent;
  final String? reason;
}
