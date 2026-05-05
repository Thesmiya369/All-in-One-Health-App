import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/domain/user.dart';
import 'admin_controller.dart';

class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(adminUsersProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'User Management',
            subtitle: 'Manage real local accounts stored in Hive.',
          ),
          const SizedBox(height: 16),
          usersAsync.when(
            data: (users) => GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Registered Accounts',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Promote or demote users between standard and admin access.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
                  ),
                  const SizedBox(height: 16),
                  if (users.isEmpty)
                    const Text('No users found in local storage.')
                  else
                    for (final user in users) ...[
                      _UserTile(user: user),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
            loading: () => const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            )),
            error: (error, _) => GlassCard(
              child: Text(
                'Failed to load users: $error',
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserTile extends ConsumerWidget {
  const _UserTile({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: user.isAdmin ? AppColors.sage700 : AppColors.sage200,
                child: Text(
                  user.initials,
                  style: TextStyle(color: user.isAdmin ? Colors.white : AppColors.sage800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(user.email, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: user.isAdmin ? AppColors.sage100 : AppColors.sage50,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  user.isAdmin ? 'Admin' : 'User',
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.sage700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Phone: ${user.phone}', style: const TextStyle(color: AppColors.sage700)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton(
                onPressed: user.isAdmin
                    ? null
                    : () async {
                        await ref.read(adminUserRoleControllerProvider).setRole(
                          email: user.email,
                          role: UserRole.admin,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${user.email} promoted to admin.')),
                          );
                        }
                      },
                style: FilledButton.styleFrom(backgroundColor: AppColors.sage700),
                child: const Text('Promote'),
              ),
              OutlinedButton(
                onPressed: !user.isAdmin
                    ? null
                    : () async {
                        await ref.read(adminUserRoleControllerProvider).setRole(
                          email: user.email,
                          role: UserRole.user,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${user.email} downgraded to user.')),
                          );
                        }
                      },
                child: const Text('Demote'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
