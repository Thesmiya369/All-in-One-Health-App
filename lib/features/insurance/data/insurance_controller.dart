import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/hive_service.dart';
import '../../../services/health_documents_service.dart';
import '../../../services/notifications_service.dart';
import 'insurance_api_service.dart';
import '../domain/insurance_models.dart';

class InsuranceState {
  const InsuranceState({
    this.isLoading = true,
    this.policies = const <InsurancePolicy>[],
    this.claims = const <InsuranceClaim>[],
    this.documents = const <InsuranceDocument>[],
    this.alerts = const <InsuranceAlert>[],
    this.error,
    this.hospitalIntegration = const InsuranceHospitalIntegration(
      searchRadiusKm: 10,
      googleMapsReady: false,
    ),
  });

  final bool isLoading;
  final List<InsurancePolicy> policies;
  final List<InsuranceClaim> claims;
  final List<InsuranceDocument> documents;
  final List<InsuranceAlert> alerts;
  final String? error;
  final InsuranceHospitalIntegration hospitalIntegration;

  InsuranceState copyWith({
    bool? isLoading,
    List<InsurancePolicy>? policies,
    List<InsuranceClaim>? claims,
    List<InsuranceDocument>? documents,
    List<InsuranceAlert>? alerts,
    String? error,
    bool clearError = false,
    InsuranceHospitalIntegration? hospitalIntegration,
  }) {
    return InsuranceState(
      isLoading: isLoading ?? this.isLoading,
      policies: policies ?? this.policies,
      claims: claims ?? this.claims,
      documents: documents ?? this.documents,
      alerts: alerts ?? this.alerts,
      error: clearError ? null : (error ?? this.error),
      hospitalIntegration: hospitalIntegration ?? this.hospitalIntegration,
    );
  }

  InsuranceDashboardSummary get summary {
    final totalCoverage = policies.fold<double>(0, (sum, policy) => sum + policy.coverageAmount);
    final usedCoverage = claims
        .where((claim) => claim.status == InsuranceClaimStatus.approved)
        .fold<double>(0, (sum, claim) => sum + claim.claimAmount);
    final pendingClaimsAmount = claims
        .where((claim) => claim.status == InsuranceClaimStatus.pending)
        .fold<double>(0, (sum, claim) => sum + claim.claimAmount);
    final rejectedClaimsCount =
        claims.where((claim) => claim.status == InsuranceClaimStatus.rejected).length;
    final expiringPoliciesCount = policies.where((policy) {
      final remainingDays = policy.expiryDate.difference(DateTime.now()).inDays;
      return remainingDays >= 0 && remainingDays <= 10;
    }).length;
    return InsuranceDashboardSummary(
      totalCoverage: totalCoverage,
      usedCoverage: usedCoverage,
      remainingCoverage: max(0, totalCoverage - usedCoverage),
      approvedClaimsAmount: usedCoverage,
      pendingClaimsAmount: pendingClaimsAmount,
      rejectedClaimsCount: rejectedClaimsCount,
      expiringPoliciesCount: expiringPoliciesCount,
      documentsCount: documents.length,
    );
  }

  List<InsuranceInsight> get insights {
    final items = <InsuranceInsight>[];
    final coverage = summary;

    if (coverage.totalCoverage > 0) {
      final usedPercent = (coverage.usageRatio * 100).round();
      items.add(
        InsuranceInsight(
          title: 'Coverage usage',
          message: 'You have used $usedPercent% of your total insurance coverage.',
        ),
      );
    }

    for (final policy in policies) {
      final days = policy.expiryDate.difference(DateTime.now()).inDays;
      if (days >= 0 && days <= 10) {
        items.add(
          InsuranceInsight(
            title: 'Policy expires soon',
            message: '${policy.companyName} policy ${policy.policyNumber} expires in $days day${days == 1 ? '' : 's'}.',
          ),
        );
      }
      final premiumDue = policy.premiumDueDate;
      if (premiumDue != null) {
        final dueDays = premiumDue.difference(DateTime.now()).inDays;
        if (dueDays >= 0 && dueDays <= 7) {
          items.add(
            InsuranceInsight(
              title: 'Premium due',
              message: 'Premium for ${policy.companyName} is due in $dueDays day${dueDays == 1 ? '' : 's'}.',
            ),
          );
        }
      }
    }

    for (final claim in claims.where((item) => item.status == InsuranceClaimStatus.rejected)) {
      items.add(
        InsuranceInsight(
          title: 'Claim rejected',
          message: '${claim.hospitalName} claim was rejected. Review attached documents and insurer notes.',
        ),
      );
    }

    if (items.isEmpty) {
      items.add(
        const InsuranceInsight(
          title: 'Insurance module ready',
          message: 'Add policies, claims, and documents to start generating renewal and coverage insights.',
        ),
      );
    }
    return items;
  }
}

class PickedInsuranceDocument {
  const PickedInsuranceDocument({
    required this.fileName,
    required this.bytes,
    required this.kind,
    this.mimeType = '',
  });

  final String fileName;
  final Uint8List bytes;
  final InsuranceDocumentKind kind;
  final String mimeType;
}

class InsuranceController extends StateNotifier<InsuranceState> {
  InsuranceController(this._notifications, this._api) : super(const InsuranceState()) {
    _load();
  }

  static const String _policiesKey = 'insurance_policies';
  static const String _claimsKey = 'insurance_claims';
  static const String _documentsKey = 'insurance_documents';
  static const String _alertsKey = 'insurance_alerts';

  final NotificationsService _notifications;
  final InsuranceApiService _api;

  Future<void> _load() async {
    try {
      final box = await HiveService.openBox(HiveService.healthBoxName);
      final policiesRaw = (box.get(_policiesKey, defaultValue: <dynamic>[]) as List);
      final claimsRaw = (box.get(_claimsKey, defaultValue: <dynamic>[]) as List);
      final documentsRaw = (box.get(_documentsKey, defaultValue: <dynamic>[]) as List);
      final alertsRaw = (box.get(_alertsKey, defaultValue: <dynamic>[]) as List);

      var policies = policiesRaw
          .whereType<Map>()
          .map((entry) => InsurancePolicy.fromMap(Map<dynamic, dynamic>.from(entry)))
          .toList();
      var claims = claimsRaw
          .whereType<Map>()
          .map((entry) => InsuranceClaim.fromMap(Map<dynamic, dynamic>.from(entry)))
          .toList();
      var documents = documentsRaw
          .whereType<Map>()
          .map((entry) => InsuranceDocument.fromMap(Map<dynamic, dynamic>.from(entry)))
          .toList();
      var alerts = alertsRaw
          .whereType<Map>()
          .map((entry) => InsuranceAlert.fromMap(Map<dynamic, dynamic>.from(entry)))
          .toList();

      String? remoteSyncError;
      if (_api.isConfigured) {
        try {
          final remote = await _api.fetchState();
          policies = remote.policies;
          claims = remote.claims;
          documents = remote.documents;
          alerts = remote.alerts;
          await _saveData(
            policies: policies,
            claims: claims,
            documents: documents,
            alerts: alerts,
          );
        } catch (error) {
          remoteSyncError = error.toString().replaceFirst('Exception: ', '');
        }
      }

      if (!_api.isConfigured && policies.isEmpty && claims.isEmpty && documents.isEmpty) {
        alerts = const <InsuranceAlert>[];
      }

      state = state.copyWith(
        isLoading: false,
        policies: _sortPolicies(policies),
        claims: _sortClaims(claims),
        documents: _sortDocuments(documents),
        alerts: alerts,
        error: remoteSyncError,
        clearError: remoteSyncError == null,
      );
      await _syncNotifications();
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> addOrUpdatePolicy(
    InsurancePolicy policy, {
    List<PickedInsuranceDocument> newDocuments = const <PickedInsuranceDocument>[],
  }) async {
    final storedDocuments = await _storeDocuments(
      policyId: policy.id,
      documents: newDocuments,
    );
    final nextDocuments = _sortDocuments([...state.documents, ...storedDocuments]);
    final mergedPolicy = InsurancePolicy(
      id: policy.id,
      companyName: policy.companyName,
      policyNumber: policy.policyNumber,
      policyHolderName: policy.policyHolderName,
      coverageAmount: policy.coverageAmount,
      premiumAmount: policy.premiumAmount,
      startDate: policy.startDate,
      expiryDate: policy.expiryDate,
      familyMembers: policy.familyMembers,
      notes: policy.notes,
      premiumDueDate: policy.premiumDueDate,
      documentIds: {...policy.documentIds, ...storedDocuments.map((doc) => doc.id)}.toList(),
    );

    final exists = state.policies.any((item) => item.id == policy.id);
    final nextPolicies = exists
        ? state.policies.map((item) => item.id == policy.id ? mergedPolicy : item).toList()
        : [...state.policies, mergedPolicy];
    final nextAlerts = _buildAlertsForPolicies(nextPolicies);

    state = state.copyWith(
      policies: _sortPolicies(nextPolicies),
      documents: nextDocuments,
      alerts: nextAlerts,
      clearError: true,
    );
    await _saveState();
    await _syncNotifications();
  }

  Future<void> deletePolicy(String policyId) async {
    final claimIdsToDelete = state.claims.where((claim) => claim.policyId == policyId).map((item) => item.id).toSet();
    final policyDocIds = state.documents.where((document) => document.policyId == policyId).map((item) => item.id).toSet();
    final claimDocIds = state.documents.where((document) => claimIdsToDelete.contains(document.claimId)).map((item) => item.id).toSet();
    final documentIdsToDelete = {...policyDocIds, ...claimDocIds};
    final documentsToDelete = state.documents.where((document) => documentIdsToDelete.contains(document.id)).toList();

    for (final document in documentsToDelete) {
      await _deleteStoredFile(document.storagePath);
    }

    state = state.copyWith(
      policies: state.policies.where((policy) => policy.id != policyId).toList(),
      claims: state.claims.where((claim) => claim.policyId != policyId).toList(),
      documents: state.documents.where((document) => !documentIdsToDelete.contains(document.id)).toList(),
      alerts: state.alerts.where((alert) => alert.policyId != policyId).toList(),
      clearError: true,
    );
    await _saveState();
  }

  Future<void> addOrUpdateClaim(
    InsuranceClaim claim, {
    List<PickedInsuranceDocument> newDocuments = const <PickedInsuranceDocument>[],
  }) async {
    final storedDocuments = await _storeDocuments(
      policyId: claim.policyId,
      claimId: claim.id,
      linkedHealthRecordIds: claim.linkedHealthRecordIds,
      linkedHealthRecordTitles: claim.linkedHealthRecordTitles,
      documents: newDocuments,
    );
    final nextDocuments = _sortDocuments([...state.documents, ...storedDocuments]);
    final mergedClaim = InsuranceClaim(
      id: claim.id,
      policyId: claim.policyId,
      hospitalName: claim.hospitalName,
      claimAmount: claim.claimAmount,
      claimDate: claim.claimDate,
      status: claim.status,
      memberId: claim.memberId,
      memberName: claim.memberName,
      notes: claim.notes,
      documentIds: {...claim.documentIds, ...storedDocuments.map((doc) => doc.id)}.toList(),
      linkedHealthRecordIds: claim.linkedHealthRecordIds,
      linkedHealthRecordTitles: claim.linkedHealthRecordTitles,
    );

    final exists = state.claims.any((item) => item.id == claim.id);
    final nextClaims = exists
        ? state.claims.map((item) => item.id == claim.id ? mergedClaim : item).toList()
        : [...state.claims, mergedClaim];
    state = state.copyWith(
      claims: _sortClaims(nextClaims),
      documents: nextDocuments,
      clearError: true,
    );
    await _saveState();
  }

  Future<void> deleteClaim(String claimId) async {
    final documentIds = state.documents.where((document) => document.claimId == claimId).map((item) => item.id).toSet();
    final claimDocs = state.documents.where((document) => documentIds.contains(document.id)).toList();
    for (final document in claimDocs) {
      await _deleteStoredFile(document.storagePath);
    }

    state = state.copyWith(
      claims: state.claims.where((claim) => claim.id != claimId).toList(),
      documents: state.documents.where((document) => !documentIds.contains(document.id)).toList(),
      clearError: true,
    );
    await _saveState();
  }

  Future<void> deleteDocument(String documentId) async {
    final matches = state.documents.where((item) => item.id == documentId);
    if (matches.isEmpty) return;
    final document = matches.first;
    await _deleteStoredFile(document.storagePath);

    final nextPolicies = state.policies
        .map((policy) => InsurancePolicy(
              id: policy.id,
              companyName: policy.companyName,
              policyNumber: policy.policyNumber,
              policyHolderName: policy.policyHolderName,
              coverageAmount: policy.coverageAmount,
              premiumAmount: policy.premiumAmount,
              startDate: policy.startDate,
              expiryDate: policy.expiryDate,
              familyMembers: policy.familyMembers,
              notes: policy.notes,
              premiumDueDate: policy.premiumDueDate,
              documentIds: policy.documentIds.where((id) => id != documentId).toList(),
            ))
        .toList();
    final nextClaims = state.claims
        .map((claim) => InsuranceClaim(
              id: claim.id,
              policyId: claim.policyId,
              hospitalName: claim.hospitalName,
              claimAmount: claim.claimAmount,
              claimDate: claim.claimDate,
              status: claim.status,
              memberId: claim.memberId,
              memberName: claim.memberName,
              notes: claim.notes,
              documentIds: claim.documentIds.where((id) => id != documentId).toList(),
              linkedHealthRecordIds: claim.linkedHealthRecordIds,
              linkedHealthRecordTitles: claim.linkedHealthRecordTitles,
            ))
        .toList();

    state = state.copyWith(
      policies: nextPolicies,
      claims: nextClaims,
      documents: state.documents.where((item) => item.id != documentId).toList(),
      clearError: true,
    );
    await _saveState();
  }

  List<InsuranceClaim> claimsForPolicy(String policyId) {
    return state.claims.where((claim) => claim.policyId == policyId).toList();
  }

  double usedByPolicy(String policyId) {
    return state.claims
        .where((claim) => claim.policyId == policyId && claim.status == InsuranceClaimStatus.approved)
        .fold<double>(0, (sum, claim) => sum + claim.claimAmount);
  }

  double usedByMember(String policyId, String memberId) {
    return state.claims
        .where(
          (claim) =>
              claim.policyId == policyId &&
              claim.memberId == memberId &&
              claim.status == InsuranceClaimStatus.approved,
        )
        .fold<double>(0, (sum, claim) => sum + claim.claimAmount);
  }

  List<InsuranceDocument> documentsForPolicy(String policyId) {
    return state.documents.where((document) => document.policyId == policyId).toList();
  }

  List<InsuranceDocument> documentsForClaim(String claimId) {
    return state.documents.where((document) => document.claimId == claimId).toList();
  }

  String claimGuidanceText(InsuranceClaim claim) {
    switch (claim.status) {
      case InsuranceClaimStatus.pending:
        return '1. Upload hospital bills\n2. Attach policy card and discharge summary\n3. Monitor insurer review';
      case InsuranceClaimStatus.approved:
        return '1. Download approval proof\n2. Save settlement bill\n3. Track remaining coverage';
      case InsuranceClaimStatus.rejected:
        return '1. Check missing documents\n2. Review rejection reason\n3. Re-submit corrected documents';
    }
  }

  Future<List<PickedInsuranceDocument>> pickDocuments(InsuranceDocumentKind kind) async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
    );
    if (result == null) return const <PickedInsuranceDocument>[];

    return result.files
        .where((file) => file.bytes != null && file.bytes!.isNotEmpty)
        .map(
          (file) => PickedInsuranceDocument(
            fileName: file.name,
            bytes: file.bytes!,
            kind: kind,
            mimeType: _guessMimeType(file.name),
          ),
        )
        .toList();
  }

  Future<void> _saveState() {
    return _saveData(
      policies: state.policies,
      claims: state.claims,
      documents: state.documents,
      alerts: state.alerts,
    );
  }

  Future<void> _saveData({
    required List<InsurancePolicy> policies,
    required List<InsuranceClaim> claims,
    required List<InsuranceDocument> documents,
    required List<InsuranceAlert> alerts,
  }) async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    await box.put(_policiesKey, policies.map((policy) => policy.toMap()).toList());
    await box.put(_claimsKey, claims.map((claim) => claim.toMap()).toList());
    await box.put(_documentsKey, documents.map((document) => document.toMap()).toList());
    await box.put(_alertsKey, alerts.map((alert) => alert.toMap()).toList());
    if (_api.isConfigured) {
      try {
        await _api.pushState(
          policies: policies,
          claims: claims,
          documents: documents,
          alerts: alerts,
        );
      } catch (error) {
        state = state.copyWith(
          error:
              'Saved locally, but backend sync failed: ${error.toString().replaceFirst('Exception: ', '')}',
        );
      }
    }
  }

  Future<List<InsuranceDocument>> _storeDocuments({
    String? policyId,
    String? claimId,
    List<String> linkedHealthRecordIds = const <String>[],
    List<String> linkedHealthRecordTitles = const <String>[],
    required List<PickedInsuranceDocument> documents,
  }) async {
    if (documents.isEmpty) return const <InsuranceDocument>[];
    final dir = kIsWeb ? null : await _documentsDirectory();
    final output = <InsuranceDocument>[];

    for (final document in documents) {
      final extension = _fileExtension(document.fileName);
      String storagePath = '';
      if (!kIsWeb && dir != null) {
        final storedName = '${DateTime.now().millisecondsSinceEpoch}_${_randomSuffix()}$extension';
        final targetPath = '${dir.path}${Platform.pathSeparator}$storedName';
        final file = File(targetPath);
        await file.writeAsBytes(document.bytes, flush: true);
        storagePath = file.path;
      }

      final fileDataBase64 = base64Encode(document.bytes);
      final inlinePreview = _isImageName(document.fileName) ? fileDataBase64 : '';

      output.add(
        InsuranceDocument(
          id: _id(),
          fileName: document.fileName,
          storagePath: storagePath,
          kind: document.kind,
          createdAt: DateTime.now(),
          policyId: policyId,
          claimId: claimId,
          mimeType: document.mimeType,
          inlinePreviewBase64: inlinePreview,
          fileDataBase64: fileDataBase64,
          linkedHealthRecordIds: linkedHealthRecordIds,
          linkedHealthRecordTitles: linkedHealthRecordTitles,
        ),
      );
    }
    return output;
  }

  Future<Directory> _documentsDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    final directory = Directory('${base.path}${Platform.pathSeparator}insurance_documents');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<void> _deleteStoredFile(String path) async {
    if (path.trim().isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup only.
    }
  }

  Future<void> _syncNotifications() async {
    for (final alert in state.alerts) {
      await _notifications.scheduleOneTimeReminder(
        id: _notificationId(alert.id),
        title: alert.type == InsuranceAlertType.expiry ? 'Policy renewal reminder' : 'Premium payment reminder',
        body: alert.message,
        dateTime: alert.scheduledFor,
        channelId: 'health_alerts',
        channelName: 'Health Alerts',
      );
    }
  }

  List<InsurancePolicy> _sortPolicies(List<InsurancePolicy> policies) {
    final next = [...policies];
    next.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return next;
  }

  List<InsuranceClaim> _sortClaims(List<InsuranceClaim> claims) {
    final next = [...claims];
    next.sort((a, b) => b.claimDate.compareTo(a.claimDate));
    return next;
  }

  List<InsuranceDocument> _sortDocuments(List<InsuranceDocument> documents) {
    final next = [...documents];
    next.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return next;
  }

  List<InsuranceAlert> _buildAlertsForPolicies(List<InsurancePolicy> policies) {
    final alerts = <InsuranceAlert>[];
    for (final policy in policies) {
      alerts.add(
        InsuranceAlert(
          id: 'expiry_${policy.id}',
          policyId: policy.id,
          type: InsuranceAlertType.expiry,
          scheduledFor: policy.expiryDate.subtract(const Duration(days: 10)),
          message: '${policy.companyName} policy ${policy.policyNumber} expires on ${policy.expiryDate.toIso8601String().split('T').first}.',
        ),
      );
      if (policy.premiumDueDate != null) {
        alerts.add(
          InsuranceAlert(
            id: 'premium_${policy.id}',
            policyId: policy.id,
            type: InsuranceAlertType.premiumDue,
            scheduledFor: policy.premiumDueDate!,
            message: 'Premium payment of ${policy.premiumAmount.toStringAsFixed(0)} is due for ${policy.companyName}.',
          ),
        );
      }
    }
    return alerts;
  }
  String _id() {
    final now = DateTime.now().microsecondsSinceEpoch;
    return '${now}_${_randomSuffix()}';
  }

  String _randomSuffix() {
    return Random().nextInt(999999).toString().padLeft(6, '0');
  }

  int _notificationId(String source) {
    return source.hashCode.abs() % 2147483647;
  }

  String _guessMimeType(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'application/octet-stream';
  }

  String _fileExtension(String name) {
    final dotIndex = name.lastIndexOf('.');
    if (dotIndex == -1) return '';
    return name.substring(dotIndex);
  }

  bool _isImageName(String name) {
    final lower = name.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif');
  }
}

final insuranceProvider =
    StateNotifierProvider<InsuranceController, InsuranceState>((ref) {
  return InsuranceController(
    ref.watch(notificationsProvider),
    InsuranceApiService(),
  );
});

final insuranceLinkedRecordsProvider = Provider<List<HealthDocumentRecord>>((ref) {
  return ref.watch(healthDocumentsProvider).records;
});
