import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../services/emergency_contacts_service.dart';
import '../../auth/presentation/auth_controller.dart';

class EmergencyScreen extends ConsumerStatefulWidget {
  const EmergencyScreen({super.key});

  @override
  ConsumerState<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends ConsumerState<EmergencyScreen> {
  final TextEditingController _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final emergency = ref.watch(emergencyContactsProvider);
    final controller = ref.read(emergencyContactsProvider.notifier);
    final defaultContact = emergency.defaultContact;

    if (_messageController.text != emergency.defaultMessage) {
      _messageController.value = TextEditingValue(
        text: emergency.defaultMessage,
        selection: TextSelection.collapsed(offset: emergency.defaultMessage.length),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Emergency Support',
            subtitle: 'Add contacts, set a default, and call instantly when needed.',
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Emergency Alert',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(
                  'Send an emergency alert and quickly call your default emergency number.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
                ),
                const SizedBox(height: 12),
                if (defaultContact != null)
                  Text(
                    'Default: ${defaultContact.name} (${defaultContact.phone})',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage700),
                  ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        final userLabel = user?.name ?? 'this user';
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Emergency alert queued for $userLabel and linked contacts.'),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.sos),
                      label: const Text('Send Alert'),
                    ),
                    OutlinedButton.icon(
                      onPressed: defaultContact == null
                          ? null
                          : () async {
                              final result = await controller.triggerDefaultEmergency();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result.callPlaced
                                        ? 'Emergency call placed${result.smsSent ? ' and SMS sent' : ''}.'
                                        : (result.reason ?? 'Unable to place emergency call.'),
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.call),
                      label: const Text('Call Default Now'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Default Emergency Message (Optional)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  'This SMS is sent to your default contact when you use emergency call.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _messageController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Example: I need urgent help. Please call me immediately.',
                    prefixIcon: Icon(Icons.message_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await controller.setDefaultMessage(_messageController.text);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Default emergency message saved.')),
                      );
                    },
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save Message'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Emergency Contacts',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () => _showContactSheet(context),
                      child: const Text('Add Contact'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (emergency.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: CircularProgressIndicator(),
                  ),
                if (emergency.error != null && !emergency.isLoading)
                  Text(
                    emergency.error!,
                    style: const TextStyle(color: AppColors.danger, fontSize: 12),
                  ),
                if (!emergency.isLoading && emergency.contacts.isEmpty)
                  const Text('No contacts available. Add one to get started.'),
                if (!emergency.isLoading)
                  for (final contact in emergency.contacts) ...[
                    _ContactTile(
                      contact: contact,
                      isDefault: emergency.defaultContactId == contact.id,
                      onEdit: contact.isSystem ? null : () => _showContactSheet(context, existing: contact),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showContactSheet(BuildContext context, {EmergencyContact? existing}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final phoneController = TextEditingController(text: existing?.phone ?? '');
    final labelController = TextEditingController(text: existing?.label ?? '');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? 'Add Emergency Contact' : 'Edit Emergency Contact',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.call_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: labelController,
                decoration: const InputDecoration(
                  labelText: 'Label (optional)',
                  prefixIcon: Icon(Icons.label_outline),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final phone = phoneController.text.trim();
                    final label = labelController.text.trim();
                    if (name.isEmpty || phone.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Name and phone are required.')),
                      );
                      return;
                    }
                    if (existing == null) {
                      await ref.read(emergencyContactsProvider.notifier).addContact(
                            name: name,
                            phone: phone,
                            label: label,
                          );
                    } else {
                      await ref.read(emergencyContactsProvider.notifier).updateContact(
                            id: existing.id,
                            name: name,
                            phone: phone,
                            label: label,
                          );
                    }
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(existing == null ? 'Save Contact' : 'Save Changes'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ContactTile extends ConsumerWidget {
  const _ContactTile({
    required this.contact,
    required this.isDefault,
    this.onEdit,
  });

  final EmergencyContact contact;
  final bool isDefault;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_pin, color: AppColors.sage600),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(contact.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      '${contact.label} - ${contact.phone}',
                      style: const TextStyle(color: AppColors.sage600, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (isDefault)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.sage100,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Default',
                    style: TextStyle(color: AppColors.sage700, fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () async {
                  final result = await ref.read(emergencyContactsProvider.notifier).triggerDefaultEmergency();
                  if (!context.mounted) return;
                  if (isDefault) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          result.callPlaced
                              ? 'Emergency call placed${result.smsSent ? ' and SMS sent' : ''}.'
                              : (result.reason ?? 'Unable to place emergency call.'),
                        ),
                      ),
                    );
                    return;
                  }
                  final ok = await ref.read(emergencyContactsProvider.notifier).callContact(contact);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok ? 'Calling ${contact.name}...' : 'Unable to place call on this device.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.call),
                label: const Text('Call'),
              ),
              OutlinedButton(
                onPressed: isDefault
                    ? null
                    : () => ref.read(emergencyContactsProvider.notifier).setDefaultContact(contact.id),
                child: const Text('Set Default'),
              ),
              if (onEdit != null)
                TextButton(
                  onPressed: onEdit,
                  child: const Text('Edit'),
                ),
              if (!contact.isSystem)
                TextButton(
                  onPressed: () => ref.read(emergencyContactsProvider.notifier).removeContact(contact.id),
                  child: const Text('Remove'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
