import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../data/insurance_controller.dart';
import '../domain/insurance_models.dart';

enum _InsuranceViewTab { dashboard, policies, claims, documents }

class InsuranceScreen extends ConsumerStatefulWidget {
  const InsuranceScreen({super.key});

  @override
  ConsumerState<InsuranceScreen> createState() => _InsuranceScreenState();
}

class _InsuranceScreenState extends ConsumerState<InsuranceScreen> {
  _InsuranceViewTab _selectedTab = _InsuranceViewTab.dashboard;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(insuranceProvider);
    final controller = ref.read(insuranceProvider.notifier);
    final summary = state.summary;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Insurance Management',
            subtitle: 'Policies, documents, claims, alerts, and family coverage in one workspace.',
            trailing: FilledButton.icon(
              onPressed: () => _openPolicySheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Policy'),
            ),
          ),
          const SizedBox(height: 16),
          if (state.error != null) ...[
            GlassCard(
              child: Text(
                state.error!,
                style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 16),
          ],
          _heroSummary(summary),
          const SizedBox(height: 16),
          _tabSelector(),
          const SizedBox(height: 16),
          if (state.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            switch (_selectedTab) {
              _InsuranceViewTab.dashboard => _dashboardTab(state, controller),
              _InsuranceViewTab.policies => _policiesTab(state, controller),
              _InsuranceViewTab.claims => _claimsTab(state, controller),
              _InsuranceViewTab.documents => _documentsTab(state, controller),
            },
        ],
      ),
    );
  }

  Widget _heroSummary(InsuranceDashboardSummary summary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDFF6EC), Color(0xFFF7FBF8), Color(0xFFE8F0FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Coverage Summary Dashboard',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Used coverage updates automatically from approved claims and remaining coverage is recalculated in real time.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage700),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metricTile('Total Coverage', _currency(summary.totalCoverage), Icons.shield_outlined),
              _metricTile('Used Amount', _currency(summary.usedCoverage), Icons.receipt_long_outlined),
              _metricTile('Remaining', _currency(summary.remainingCoverage), Icons.account_balance_wallet_outlined),
              _metricTile('Documents', summary.documentsCount.toString(), Icons.folder_open_outlined),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 12,
              value: summary.usageRatio,
              backgroundColor: Colors.white,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.sage500),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(summary.usageRatio * 100).round()}% of total coverage consumed',
            style: const TextStyle(color: AppColors.sage700, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _metricTile(String label, String value, IconData icon) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.82),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.sage100,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.sage700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _tabChip(_InsuranceViewTab.dashboard, 'Dashboard'),
        _tabChip(_InsuranceViewTab.policies, 'Policies'),
        _tabChip(_InsuranceViewTab.claims, 'Claims'),
        _tabChip(_InsuranceViewTab.documents, 'Documents'),
      ],
    );
  }

  Widget _tabChip(_InsuranceViewTab tab, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedTab == tab,
      onSelected: (_) {
        setState(() {
          _selectedTab = tab;
        });
      },
    );
  }

  Widget _dashboardTab(InsuranceState state, InsuranceController controller) {
    final summary = state.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: 420,
              child: GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Smart Insights', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    for (final insight in state.insights)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _infoTile(
                          icon: Icons.auto_awesome_outlined,
                          title: insight.title,
                          message: insight.message,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 420,
              child: GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Renewal & Payment Alerts', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    if (state.alerts.isEmpty)
                      const Text('No scheduled alerts yet.')
                    else
                      for (final alert in state.alerts.take(6))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _infoTile(
                            icon: alert.type == InsuranceAlertType.expiry ? Icons.event_busy_outlined : Icons.payments_outlined,
                            title: alert.type == InsuranceAlertType.expiry ? 'Expiry reminder' : 'Premium reminder',
                            message: '${alert.message} Scheduled for ${_dateTime(alert.scheduledFor)}',
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: 420,
              child: GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Claim Guidance System', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    _guidanceStep('1', 'Upload hospital bills and policy card'),
                    _guidanceStep('2', 'Attach supporting documents and linked medical records'),
                    _guidanceStep('3', 'Track pending, approved, or rejected status'),
                    const SizedBox(height: 10),
                    Text(
                      'Approved claims: ${_currency(summary.approvedClaimsAmount)} | Pending claims: ${_currency(summary.pendingClaimsAmount)} | Rejected claims: ${summary.rejectedClaimsCount}',
                      style: const TextStyle(color: AppColors.sage700),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 420,
              child: GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hospital Finder Integration', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    _infoTile(
                      icon: Icons.local_hospital_outlined,
                      title: 'Network hospital readiness',
                      message:
                          'Search radius: ${state.hospitalIntegration.searchRadiusKm.toStringAsFixed(0)} km. ${state.hospitalIntegration.networkHint}',
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Prepared fields are in place to connect insurer network hospitals and Google Maps based discovery later.',
                      style: TextStyle(color: AppColors.sage700),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _policiesTab(InsuranceState state, InsuranceController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          color: const Color(0xFFF7FBF8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Add and manage multiple insurance policies, family members, and linked documents.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.sage700),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => _openPolicySheet(context),
                icon: const Icon(Icons.add),
                label: const Text('New Policy'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (state.policies.isEmpty)
          const GlassCard(child: Text('No policies yet. Add your first insurance policy to begin.'))
        else
          for (final policy in state.policies) ...[
            _policyCard(policy, controller),
            const SizedBox(height: 14),
          ],
      ],
    );
  }

  Widget _claimsTab(InsuranceState state, InsuranceController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          color: const Color(0xFFF7FBF8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Track claims with hospital details, member usage, linked medical records, and document attachments.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.sage700),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: state.policies.isEmpty ? null : () => _openClaimSheet(context),
                icon: const Icon(Icons.add),
                label: const Text('New Claim'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (state.claims.isEmpty)
          const GlassCard(child: Text('No claims yet. Add a claim after you save at least one policy.'))
        else
          for (final claim in state.claims) ...[
            _claimCard(claim, state, controller),
            const SizedBox(height: 14),
          ],
      ],
    );
  }

  Widget _documentsTab(InsuranceState state, InsuranceController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          color: const Color(0xFFF7FBF8),
          child: Text(
            'Policy documents, insurance cards, claim bills, and supporting files are stored with policy and claim references for easy retrieval.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.sage700),
          ),
        ),
        const SizedBox(height: 16),
        if (state.documents.isEmpty)
          const GlassCard(child: Text('No insurance documents uploaded yet.'))
        else
          for (final document in state.documents) ...[
            _documentCard(document, state, controller),
            const SizedBox(height: 14),
          ],
      ],
    );
  }

  Future<void> _openPolicySheet(BuildContext context, {InsurancePolicy? existing}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _PolicyFormSheet(existing: existing),
    );
  }

  Future<void> _openClaimSheet(BuildContext context, {InsuranceClaim? existing, String? preselectedPolicyId}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ClaimFormSheet(
        existing: existing,
        preselectedPolicyId: preselectedPolicyId,
      ),
    );
  }

  Widget _policyCard(InsurancePolicy policy, InsuranceController controller) {
    final used = controller.usedByPolicy(policy.id);
    final docs = controller.documentsForPolicy(policy.id);
    final daysLeft = policy.expiryDate.difference(DateTime.now()).inDays;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(policy.companyName, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Policy No: ${policy.policyNumber}', style: const TextStyle(color: AppColors.sage600)),
                  ],
                ),
              ),
              _statusBadge(daysLeft <= 10 ? 'Expires Soon' : 'Active', daysLeft <= 10 ? AppColors.warning : AppColors.sage500),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _miniPill('Holder: ${policy.policyHolderName}'),
              _miniPill('Coverage: ${_currency(policy.coverageAmount)}'),
              _miniPill('Premium: ${_currency(policy.premiumAmount)}'),
              _miniPill('Expiry: ${_date(policy.expiryDate)}'),
              if (policy.premiumDueDate != null) _miniPill('Premium due: ${_date(policy.premiumDueDate!)}'),
              _miniPill('Documents: ${docs.length}'),
            ],
          ),
          const SizedBox(height: 14),
          Text('Family Members Covered', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final member in policy.familyMembers)
                _miniPill('${member.name}${member.relationship.isNotEmpty ? ' • ${member.relationship}' : ''} | Used ${_currency(controller.usedByMember(policy.id, member.id))}'),
            ],
          ),
          if (policy.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(policy.notes, style: const TextStyle(color: AppColors.sage700)),
          ],
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: policy.coverageAmount <= 0 ? 0 : (used / policy.coverageAmount).clamp(0, 1),
              backgroundColor: AppColors.sage100,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.sage500),
            ),
          ),
          const SizedBox(height: 8),
          Text('Used ${_currency(used)} of ${_currency(policy.coverageAmount)}', style: const TextStyle(color: AppColors.sage700)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => _openClaimSheet(context, preselectedPolicyId: policy.id),
                icon: const Icon(Icons.add_card_outlined),
                label: const Text('Add Claim'),
              ),
              OutlinedButton(
                onPressed: () => _openPolicySheet(context, existing: policy),
                child: const Text('Edit'),
              ),
              TextButton(
                onPressed: () => _confirmDelete(
                  title: 'Delete policy?',
                  message: 'This will remove the policy, linked claims, and related documents.',
                  onConfirm: () => controller.deletePolicy(policy.id),
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _claimCard(InsuranceClaim claim, InsuranceState state, InsuranceController controller) {
    final policy = state.policies.where((item) => item.id == claim.policyId).firstOrNull;
    final docs = controller.documentsForClaim(claim.id);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(claim.hospitalName, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      '${policy?.companyName ?? 'Unknown policy'} • ${claim.memberName.isEmpty ? 'Member not set' : claim.memberName}',
                      style: const TextStyle(color: AppColors.sage600),
                    ),
                  ],
                ),
              ),
              _statusBadge(_claimStatusLabel(claim.status), _claimStatusColor(claim.status)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _miniPill('Amount: ${_currency(claim.claimAmount)}'),
              _miniPill('Claim date: ${_date(claim.claimDate)}'),
              _miniPill('Policy: ${policy?.policyNumber ?? '-'}'),
              _miniPill('Documents: ${docs.length}'),
            ],
          ),
          if (claim.linkedHealthRecordTitles.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Linked Health Records', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final title in claim.linkedHealthRecordTitles) _miniPill(title),
              ],
            ),
          ],
          if (claim.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(claim.notes, style: const TextStyle(color: AppColors.sage700)),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FBF8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.sage200),
            ),
            child: Text(
              controller.claimGuidanceText(claim),
              style: const TextStyle(color: AppColors.sage700, height: 1.45),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _openClaimSheet(context, existing: claim),
                child: const Text('Edit'),
              ),
              TextButton(
                onPressed: () => _confirmDelete(
                  title: 'Delete claim?',
                  message: 'This will remove the claim and its attached documents.',
                  onConfirm: () => controller.deleteClaim(claim.id),
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _documentCard(InsuranceDocument document, InsuranceState state, InsuranceController controller) {
    final policy = state.policies.where((item) => item.id == document.policyId).firstOrNull;
    final claim = state.claims.where((item) => item.id == document.claimId).firstOrNull;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insert_drive_file_outlined, color: AppColors.sage600),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(document.fileName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(_documentKindLabel(document.kind), style: const TextStyle(color: AppColors.sage600)),
                  ],
                ),
              ),
              _statusBadge('Stored', AppColors.sage500),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (policy != null) _miniPill('Policy: ${policy.policyNumber}'),
              if (claim != null) _miniPill('Claim: ${claim.hospitalName}'),
              _miniPill('Added: ${_dateTime(document.createdAt)}'),
            ],
          ),
          if (document.linkedHealthRecordTitles.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final title in document.linkedHealthRecordTitles) _miniPill(title),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _documentPreview(document),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: (document.storagePath.trim().isEmpty && document.fileDataBase64.trim().isEmpty)
                    ? null
                    : () => _openExternal(document),
                icon: const Icon(Icons.open_in_new_outlined),
                label: const Text('Open'),
              ),
              TextButton(
                onPressed: () => _confirmDelete(
                  title: 'Delete document?',
                  message: 'This removes the file from insurance storage.',
                  onConfirm: () => controller.deleteDocument(document.id),
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _guidanceStep(String step, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.sage500, shape: BoxShape.circle),
            child: Text(step, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Future<void> _confirmDelete({
    required String title,
    required String message,
    required Future<void> Function() onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) {
      await onConfirm();
    }
  }

  Widget _infoTile({required IconData icon, required String title, required String message}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.sage600),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(message, style: const TextStyle(color: AppColors.sage700, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(color: AppColors.sage100, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: const TextStyle(color: AppColors.sage700, fontSize: 12)),
    );
  }

  Widget _statusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }

  Widget _documentPreview(InsuranceDocument document) {
    if (!document.isImageLike) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FBF8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.sage200),
        ),
        child: const Text('Preview available for images. PDFs and other documents can be opened from storage.'),
      );
    }
    return FutureBuilder<Uint8List?>(
      future: _loadDocumentBytes(document),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (bytes == null || bytes.isEmpty) {
          return const Text('Preview unavailable.');
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.memory(bytes, height: 220, width: double.infinity, fit: BoxFit.contain),
        );
      },
    );
  }

  Future<Uint8List?> _loadDocumentBytes(InsuranceDocument document) async {
    if (document.inlinePreviewBase64.trim().isNotEmpty) {
      return base64Decode(document.inlinePreviewBase64);
    }
    if (document.fileDataBase64.trim().isNotEmpty) {
      return base64Decode(document.fileDataBase64);
    }
    if (document.storagePath.trim().isEmpty) return null;
    try {
      final file = File(document.storagePath);
      if (!await file.exists()) return null;
      return file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> _openExternal(InsuranceDocument document) async {
    if (kIsWeb) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Open/download is only available for local stored files on device builds.')),
      );
      return;
    }
    var path = document.storagePath;
    if (path.trim().isEmpty && document.fileDataBase64.trim().isNotEmpty) {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}${Platform.pathSeparator}${document.fileName}');
      await file.writeAsBytes(base64Decode(document.fileDataBase64), flush: true);
      path = file.path;
    }
    if (path.trim().isEmpty) return;
    await launchUrl(Uri.file(path), mode: LaunchMode.externalApplication);
  }

  String _date(DateTime value) => DateFormat('dd MMM yyyy').format(value);
  String _dateTime(DateTime value) => DateFormat('dd MMM yyyy, hh:mm a').format(value);

  String _claimStatusLabel(InsuranceClaimStatus status) {
    switch (status) {
      case InsuranceClaimStatus.pending:
        return 'Pending';
      case InsuranceClaimStatus.approved:
        return 'Approved';
      case InsuranceClaimStatus.rejected:
        return 'Rejected';
    }
  }

  Color _claimStatusColor(InsuranceClaimStatus status) {
    switch (status) {
      case InsuranceClaimStatus.pending:
        return AppColors.warning;
      case InsuranceClaimStatus.approved:
        return AppColors.sage500;
      case InsuranceClaimStatus.rejected:
        return AppColors.danger;
    }
  }

  String _documentKindLabel(InsuranceDocumentKind kind) {
    switch (kind) {
      case InsuranceDocumentKind.policyDocument:
        return 'Policy Document';
      case InsuranceDocumentKind.insuranceCard:
        return 'Insurance Card';
      case InsuranceDocumentKind.claimBill:
        return 'Claim Bill';
      case InsuranceDocumentKind.supportingDocument:
        return 'Supporting Document';
      case InsuranceDocumentKind.medicalRecord:
        return 'Medical Record';
    }
  }

  String _currency(double value) {
    return NumberFormat.currency(locale: 'en_IN', symbol: 'Rs. ', decimalDigits: 0).format(value);
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

class _PolicyFormSheet extends ConsumerStatefulWidget {
  const _PolicyFormSheet({this.existing});

  final InsurancePolicy? existing;

  @override
  ConsumerState<_PolicyFormSheet> createState() => _PolicyFormSheetState();
}

class _PolicyFormSheetState extends ConsumerState<_PolicyFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _companyController;
  late final TextEditingController _numberController;
  late final TextEditingController _holderController;
  late final TextEditingController _coverageController;
  late final TextEditingController _premiumController;
  late final TextEditingController _notesController;
  late final TextEditingController _familyController;
  DateTime? _startDate;
  DateTime? _expiryDate;
  DateTime? _premiumDueDate;
  final List<PickedInsuranceDocument> _pickedPolicyDocs = <PickedInsuranceDocument>[];
  final List<PickedInsuranceDocument> _pickedCards = <PickedInsuranceDocument>[];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _companyController = TextEditingController(text: existing?.companyName ?? '');
    _numberController = TextEditingController(text: existing?.policyNumber ?? '');
    _holderController = TextEditingController(text: existing?.policyHolderName ?? '');
    _coverageController = TextEditingController(
      text: existing == null ? '' : existing.coverageAmount.toStringAsFixed(0),
    );
    _premiumController = TextEditingController(
      text: existing == null ? '' : existing.premiumAmount.toStringAsFixed(0),
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _familyController = TextEditingController(
      text: existing == null
          ? 'Self:Primary'
          : existing.familyMembers.map((member) => '${member.name}:${member.relationship}').join('\n'),
    );
    _startDate = existing?.startDate ?? DateTime.now();
    _expiryDate = existing?.expiryDate ?? DateTime.now().add(const Duration(days: 365));
    _premiumDueDate = existing?.premiumDueDate ?? DateTime.now().add(const Duration(days: 30));
  }

  @override
  void dispose() {
    _companyController.dispose();
    _numberController.dispose();
    _holderController.dispose();
    _coverageController.dispose();
    _premiumController.dispose();
    _notesController.dispose();
    _familyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.existing == null ? 'Add Policy' : 'Edit Policy', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextFormField(controller: _companyController, decoration: const InputDecoration(labelText: 'Insurance company name'), validator: _required),
                const SizedBox(height: 12),
                TextFormField(controller: _numberController, decoration: const InputDecoration(labelText: 'Policy number'), validator: _required),
                const SizedBox(height: 12),
                TextFormField(controller: _holderController, decoration: const InputDecoration(labelText: 'Policy holder name'), validator: _required),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _coverageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Coverage amount'),
                        validator: _required,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _premiumController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Premium amount'),
                        validator: _required,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _datePickerTile('Policy start date', _startDate, (value) => setState(() => _startDate = value)),
                const SizedBox(height: 10),
                _datePickerTile('Policy expiry date', _expiryDate, (value) => setState(() => _expiryDate = value)),
                const SizedBox(height: 10),
                _datePickerTile('Premium due date', _premiumDueDate, (value) => setState(() => _premiumDueDate = value)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _familyController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Family members covered',
                    helperText: 'One per line in Name:Relationship format',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(controller: _notesController, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Notes')),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(onPressed: _pickPolicyDocs, icon: const Icon(Icons.description_outlined), label: Text('Policy Docs (${_pickedPolicyDocs.length})')),
                    FilledButton.tonalIcon(onPressed: _pickCards, icon: const Icon(Icons.badge_outlined), label: Text('Insurance Cards (${_pickedCards.length})')),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: Text(_saving ? 'Saving...' : (widget.existing == null ? 'Save Policy' : 'Update Policy')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _datePickerTile(String label, DateTime? value, ValueChanged<DateTime> onChanged) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: value ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2035));
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(value == null ? 'Select date' : DateFormat('dd MMM yyyy').format(value)),
      ),
    );
  }

  Future<void> _pickPolicyDocs() async {
    final docs = await ref.read(insuranceProvider.notifier).pickDocuments(InsuranceDocumentKind.policyDocument);
    if (!mounted) return;
    setState(() => _pickedPolicyDocs.addAll(docs));
  }

  Future<void> _pickCards() async {
    final docs = await ref.read(insuranceProvider.notifier).pickDocuments(InsuranceDocumentKind.insuranceCard);
    if (!mounted) return;
    setState(() => _pickedCards.addAll(docs));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null || _expiryDate == null) return;
    setState(() => _saving = true);
    final existing = widget.existing;
    final previousMembers = existing?.familyMembers ?? const <InsuranceFamilyMember>[];
    final members = _familyController.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) {
          final parts = line.split(':');
          final previousMember = previousMembers.where((member) => member.name == parts.first.trim()).firstOrNull;
          return InsuranceFamilyMember(
            id: previousMember?.id ?? '${DateTime.now().microsecondsSinceEpoch}${line.hashCode}',
            name: parts.first.trim(),
            relationship: parts.length > 1 ? parts.sublist(1).join(':').trim() : '',
          );
        })
        .toList();
    final policy = InsurancePolicy(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      companyName: _companyController.text.trim(),
      policyNumber: _numberController.text.trim(),
      policyHolderName: _holderController.text.trim(),
      coverageAmount: double.tryParse(_coverageController.text.trim()) ?? 0,
      premiumAmount: double.tryParse(_premiumController.text.trim()) ?? 0,
      startDate: _startDate!,
      expiryDate: _expiryDate!,
      premiumDueDate: _premiumDueDate,
      familyMembers: members,
      notes: _notesController.text.trim(),
      documentIds: existing?.documentIds ?? const <String>[],
    );
    await ref.read(insuranceProvider.notifier).addOrUpdatePolicy(
          policy,
          newDocuments: [..._pickedPolicyDocs, ..._pickedCards],
        );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Required' : null;
}

class _ClaimFormSheet extends ConsumerStatefulWidget {
  const _ClaimFormSheet({this.existing, this.preselectedPolicyId});

  final InsuranceClaim? existing;
  final String? preselectedPolicyId;

  @override
  ConsumerState<_ClaimFormSheet> createState() => _ClaimFormSheetState();
}

class _ClaimFormSheetState extends ConsumerState<_ClaimFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _hospitalController;
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  String? _policyId;
  String? _memberId;
  DateTime _claimDate = DateTime.now();
  InsuranceClaimStatus _status = InsuranceClaimStatus.pending;
  final Set<String> _linkedRecordIds = <String>{};
  final Set<String> _linkedRecordTitles = <String>{};
  final List<PickedInsuranceDocument> _claimBills = <PickedInsuranceDocument>[];
  final List<PickedInsuranceDocument> _supportingDocs = <PickedInsuranceDocument>[];
  bool _showRecordPicker = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _hospitalController = TextEditingController(text: existing?.hospitalName ?? '');
    _amountController = TextEditingController(
      text: existing == null ? '' : existing.claimAmount.toStringAsFixed(0),
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _policyId = existing?.policyId ?? widget.preselectedPolicyId;
    _memberId = existing?.memberId;
    _claimDate = existing?.claimDate ?? DateTime.now();
    _status = existing?.status ?? InsuranceClaimStatus.pending;
    _linkedRecordIds.addAll(existing?.linkedHealthRecordIds ?? const <String>[]);
    _linkedRecordTitles.addAll(existing?.linkedHealthRecordTitles ?? const <String>[]);
  }

  @override
  void dispose() {
    _hospitalController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final insuranceState = ref.watch(insuranceProvider);
    final records = ref.watch(insuranceLinkedRecordsProvider);
    final selectedPolicy = insuranceState.policies.where((policy) => policy.id == _policyId).firstOrNull;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.existing == null ? 'Add Claim' : 'Edit Claim', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _policyId,
                  decoration: const InputDecoration(labelText: 'Policy reference'),
                  items: insuranceState.policies
                      .map((policy) => DropdownMenuItem(value: policy.id, child: Text('${policy.companyName} • ${policy.policyNumber}')))
                      .toList(),
                  onChanged: (value) => setState(() {
                    _policyId = value;
                    _memberId = null;
                  }),
                  validator: (value) => value == null ? 'Select a policy' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _memberId,
                  decoration: const InputDecoration(labelText: 'Family member'),
                  items: (selectedPolicy?.familyMembers ?? const <InsuranceFamilyMember>[])
                      .map((member) => DropdownMenuItem(value: member.id, child: Text('${member.name}${member.relationship.isNotEmpty ? ' • ${member.relationship}' : ''}')))
                      .toList(),
                  onChanged: (value) => setState(() => _memberId = value),
                ),
                const SizedBox(height: 12),
                TextFormField(controller: _hospitalController, decoration: const InputDecoration(labelText: 'Hospital name'), validator: _required),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Claim amount'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    final picked = await showDatePicker(context: context, initialDate: _claimDate, firstDate: DateTime(2020), lastDate: DateTime(2035));
                    if (picked != null) setState(() => _claimDate = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Date of claim'),
                    child: Text(DateFormat('dd MMM yyyy').format(_claimDate)),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<InsuranceClaimStatus>(
                  value: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: InsuranceClaimStatus.values
                      .map((status) => DropdownMenuItem(value: status, child: Text(status.name[0].toUpperCase() + status.name.substring(1))))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _status = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(controller: _notesController, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Notes')),
                const SizedBox(height: 14),
                Text('Manual Record Linking', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text(
                  'Medical records are not linked automatically. Choose them manually only if you want them attached to this claim.',
                  style: TextStyle(color: AppColors.sage700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: records.isEmpty ? null : () => setState(() => _showRecordPicker = !_showRecordPicker),
                      icon: const Icon(Icons.link_outlined),
                      label: Text(_showRecordPicker ? 'Hide Records' : 'Select Records'),
                    ),
                    if (_linkedRecordTitles.isNotEmpty)
                      TextButton(
                        onPressed: () => setState(() {
                          _linkedRecordIds.clear();
                          _linkedRecordTitles.clear();
                        }),
                        child: const Text('Clear Linked Records'),
                      ),
                  ],
                ),
                if (_linkedRecordTitles.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final title in _linkedRecordTitles) Chip(label: Text(title)),
                    ],
                  ),
                ],
                if (_showRecordPicker) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final record in records.take(12))
                        FilterChip(
                          label: Text(record.title),
                          selected: _linkedRecordIds.contains(record.id),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _linkedRecordIds.add(record.id);
                                _linkedRecordTitles.add(record.title);
                              } else {
                                _linkedRecordIds.remove(record.id);
                                _linkedRecordTitles.remove(record.title);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(onPressed: _pickClaimBills, icon: const Icon(Icons.receipt_long_outlined), label: Text('Claim Bills (${_claimBills.length})')),
                    FilledButton.tonalIcon(onPressed: _pickSupportingDocs, icon: const Icon(Icons.attach_file_outlined), label: Text('Supporting Docs (${_supportingDocs.length})')),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: Text(_saving ? 'Saving...' : (widget.existing == null ? 'Save Claim' : 'Update Claim')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickClaimBills() async {
    final docs = await ref.read(insuranceProvider.notifier).pickDocuments(InsuranceDocumentKind.claimBill);
    if (!mounted) return;
    setState(() => _claimBills.addAll(docs));
  }

  Future<void> _pickSupportingDocs() async {
    final docs = await ref.read(insuranceProvider.notifier).pickDocuments(InsuranceDocumentKind.supportingDocument);
    if (!mounted) return;
    setState(() => _supportingDocs.addAll(docs));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_policyId == null) return;
    setState(() => _saving = true);
    final insuranceState = ref.read(insuranceProvider);
    final selectedPolicy = insuranceState.policies.where((policy) => policy.id == _policyId).firstOrNull;
    final selectedMembers = selectedPolicy?.familyMembers ?? const <InsuranceFamilyMember>[];
    final selectedMember = selectedMembers.where((member) => member.id == _memberId).firstOrNull;
    final existing = widget.existing;
    final claim = InsuranceClaim(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      policyId: _policyId!,
      hospitalName: _hospitalController.text.trim(),
      claimAmount: double.tryParse(_amountController.text.trim()) ?? 0,
      claimDate: _claimDate,
      status: _status,
      memberId: _memberId,
      memberName: selectedMember?.name ?? '',
      notes: _notesController.text.trim(),
      documentIds: existing?.documentIds ?? const <String>[],
      linkedHealthRecordIds: _linkedRecordIds.toList(),
      linkedHealthRecordTitles: _linkedRecordTitles.toList(),
    );
    await ref.read(insuranceProvider.notifier).addOrUpdateClaim(
          claim,
          newDocuments: [..._claimBills, ..._supportingDocs],
        );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Required' : null;
}
