enum InsuranceDocumentKind {
  policyDocument,
  insuranceCard,
  claimBill,
  supportingDocument,
  medicalRecord,
}

enum InsuranceClaimStatus {
  pending,
  approved,
  rejected,
}

enum InsuranceAlertType {
  expiry,
  premiumDue,
}

class InsuranceFamilyMember {
  const InsuranceFamilyMember({
    required this.id,
    required this.name,
    this.relationship = '',
  });

  final String id;
  final String name;
  final String relationship;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'relationship': relationship,
    };
  }

  factory InsuranceFamilyMember.fromMap(Map<dynamic, dynamic> map) {
    return InsuranceFamilyMember(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      relationship: (map['relationship'] ?? '').toString(),
    );
  }
}

class InsuranceDocument {
  const InsuranceDocument({
    required this.id,
    required this.fileName,
    required this.storagePath,
    required this.kind,
    required this.createdAt,
    this.policyId,
    this.claimId,
    this.mimeType = '',
    this.inlinePreviewBase64 = '',
    this.fileDataBase64 = '',
    this.linkedHealthRecordIds = const <String>[],
    this.linkedHealthRecordTitles = const <String>[],
  });

  final String id;
  final String fileName;
  final String storagePath;
  final InsuranceDocumentKind kind;
  final DateTime createdAt;
  final String? policyId;
  final String? claimId;
  final String mimeType;
  final String inlinePreviewBase64;
  final String fileDataBase64;
  final List<String> linkedHealthRecordIds;
  final List<String> linkedHealthRecordTitles;

  bool get isImageLike {
    final lower = fileName.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        mimeType.startsWith('image/');
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'storagePath': storagePath,
      'kind': kind.name,
      'createdAt': createdAt.toIso8601String(),
      'policyId': policyId,
      'claimId': claimId,
      'mimeType': mimeType,
      'inlinePreviewBase64': inlinePreviewBase64,
      'fileDataBase64': fileDataBase64,
      'linkedHealthRecordIds': linkedHealthRecordIds,
      'linkedHealthRecordTitles': linkedHealthRecordTitles,
    };
  }

  factory InsuranceDocument.fromMap(Map<dynamic, dynamic> map) {
    final kindName = (map['kind'] ?? InsuranceDocumentKind.supportingDocument.name).toString();
    final kind = InsuranceDocumentKind.values.firstWhere(
      (value) => value.name == kindName,
      orElse: () => InsuranceDocumentKind.supportingDocument,
    );
    return InsuranceDocument(
      id: (map['id'] ?? '').toString(),
      fileName: (map['fileName'] ?? '').toString(),
      storagePath: (map['storagePath'] ?? '').toString(),
      kind: kind,
      createdAt: DateTime.tryParse((map['createdAt'] ?? '').toString()) ?? DateTime.now(),
      policyId: map['policyId']?.toString(),
      claimId: map['claimId']?.toString(),
      mimeType: (map['mimeType'] ?? '').toString(),
      inlinePreviewBase64: (map['inlinePreviewBase64'] ?? '').toString(),
      fileDataBase64: (map['fileDataBase64'] ?? '').toString(),
      linkedHealthRecordIds: ((map['linkedHealthRecordIds'] as List?) ?? const <dynamic>[])
          .map((entry) => entry.toString())
          .toList(),
      linkedHealthRecordTitles: ((map['linkedHealthRecordTitles'] as List?) ?? const <dynamic>[])
          .map((entry) => entry.toString())
          .toList(),
    );
  }
}

class InsurancePolicy {
  const InsurancePolicy({
    required this.id,
    required this.companyName,
    required this.policyNumber,
    required this.policyHolderName,
    required this.coverageAmount,
    required this.premiumAmount,
    required this.startDate,
    required this.expiryDate,
    required this.familyMembers,
    this.notes = '',
    this.premiumDueDate,
    this.documentIds = const <String>[],
  });

  final String id;
  final String companyName;
  final String policyNumber;
  final String policyHolderName;
  final double coverageAmount;
  final double premiumAmount;
  final DateTime startDate;
  final DateTime expiryDate;
  final List<InsuranceFamilyMember> familyMembers;
  final String notes;
  final DateTime? premiumDueDate;
  final List<String> documentIds;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'companyName': companyName,
      'policyNumber': policyNumber,
      'policyHolderName': policyHolderName,
      'coverageAmount': coverageAmount,
      'premiumAmount': premiumAmount,
      'startDate': startDate.toIso8601String(),
      'expiryDate': expiryDate.toIso8601String(),
      'familyMembers': familyMembers.map((member) => member.toMap()).toList(),
      'notes': notes,
      'premiumDueDate': premiumDueDate?.toIso8601String(),
      'documentIds': documentIds,
    };
  }

  factory InsurancePolicy.fromMap(Map<dynamic, dynamic> map) {
    final membersRaw = (map['familyMembers'] as List?) ?? const <dynamic>[];
    return InsurancePolicy(
      id: (map['id'] ?? '').toString(),
      companyName: (map['companyName'] ?? '').toString(),
      policyNumber: (map['policyNumber'] ?? '').toString(),
      policyHolderName: (map['policyHolderName'] ?? '').toString(),
      coverageAmount: ((map['coverageAmount'] ?? 0) as num).toDouble(),
      premiumAmount: ((map['premiumAmount'] ?? 0) as num).toDouble(),
      startDate: DateTime.tryParse((map['startDate'] ?? '').toString()) ?? DateTime.now(),
      expiryDate: DateTime.tryParse((map['expiryDate'] ?? '').toString()) ?? DateTime.now(),
      familyMembers: membersRaw
          .whereType<Map>()
          .map((member) => InsuranceFamilyMember.fromMap(Map<dynamic, dynamic>.from(member)))
          .toList(),
      notes: (map['notes'] ?? '').toString(),
      premiumDueDate: DateTime.tryParse((map['premiumDueDate'] ?? '').toString()),
      documentIds: ((map['documentIds'] as List?) ?? const <dynamic>[])
          .map((entry) => entry.toString())
          .toList(),
    );
  }
}

class InsuranceClaim {
  const InsuranceClaim({
    required this.id,
    required this.policyId,
    required this.hospitalName,
    required this.claimAmount,
    required this.claimDate,
    required this.status,
    this.memberId,
    this.memberName = '',
    this.notes = '',
    this.documentIds = const <String>[],
    this.linkedHealthRecordIds = const <String>[],
    this.linkedHealthRecordTitles = const <String>[],
  });

  final String id;
  final String policyId;
  final String hospitalName;
  final double claimAmount;
  final DateTime claimDate;
  final InsuranceClaimStatus status;
  final String? memberId;
  final String memberName;
  final String notes;
  final List<String> documentIds;
  final List<String> linkedHealthRecordIds;
  final List<String> linkedHealthRecordTitles;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'policyId': policyId,
      'hospitalName': hospitalName,
      'claimAmount': claimAmount,
      'claimDate': claimDate.toIso8601String(),
      'status': status.name,
      'memberId': memberId,
      'memberName': memberName,
      'notes': notes,
      'documentIds': documentIds,
      'linkedHealthRecordIds': linkedHealthRecordIds,
      'linkedHealthRecordTitles': linkedHealthRecordTitles,
    };
  }

  factory InsuranceClaim.fromMap(Map<dynamic, dynamic> map) {
    final statusName = (map['status'] ?? InsuranceClaimStatus.pending.name).toString();
    final status = InsuranceClaimStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => InsuranceClaimStatus.pending,
    );
    return InsuranceClaim(
      id: (map['id'] ?? '').toString(),
      policyId: (map['policyId'] ?? '').toString(),
      hospitalName: (map['hospitalName'] ?? '').toString(),
      claimAmount: ((map['claimAmount'] ?? 0) as num).toDouble(),
      claimDate: DateTime.tryParse((map['claimDate'] ?? '').toString()) ?? DateTime.now(),
      status: status,
      memberId: map['memberId']?.toString(),
      memberName: (map['memberName'] ?? '').toString(),
      notes: (map['notes'] ?? '').toString(),
      documentIds: ((map['documentIds'] as List?) ?? const <dynamic>[])
          .map((entry) => entry.toString())
          .toList(),
      linkedHealthRecordIds: ((map['linkedHealthRecordIds'] as List?) ?? const <dynamic>[])
          .map((entry) => entry.toString())
          .toList(),
      linkedHealthRecordTitles: ((map['linkedHealthRecordTitles'] as List?) ?? const <dynamic>[])
          .map((entry) => entry.toString())
          .toList(),
    );
  }
}

class InsuranceAlert {
  const InsuranceAlert({
    required this.id,
    required this.policyId,
    required this.type,
    required this.scheduledFor,
    required this.message,
  });

  final String id;
  final String policyId;
  final InsuranceAlertType type;
  final DateTime scheduledFor;
  final String message;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'policyId': policyId,
      'type': type.name,
      'scheduledFor': scheduledFor.toIso8601String(),
      'message': message,
    };
  }

  factory InsuranceAlert.fromMap(Map<dynamic, dynamic> map) {
    final typeName = (map['type'] ?? InsuranceAlertType.expiry.name).toString();
    final type = InsuranceAlertType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => InsuranceAlertType.expiry,
    );
    return InsuranceAlert(
      id: (map['id'] ?? '').toString(),
      policyId: (map['policyId'] ?? '').toString(),
      type: type,
      scheduledFor: DateTime.tryParse((map['scheduledFor'] ?? '').toString()) ?? DateTime.now(),
      message: (map['message'] ?? '').toString(),
    );
  }
}

class InsuranceHospitalIntegration {
  const InsuranceHospitalIntegration({
    required this.searchRadiusKm,
    required this.googleMapsReady,
    this.lastSyncStatus = 'Not connected',
    this.networkHint = 'Ready for Google Maps Places and insurer network APIs.',
  });

  final double searchRadiusKm;
  final bool googleMapsReady;
  final String lastSyncStatus;
  final String networkHint;
}

class InsuranceDashboardSummary {
  const InsuranceDashboardSummary({
    required this.totalCoverage,
    required this.usedCoverage,
    required this.remainingCoverage,
    required this.approvedClaimsAmount,
    required this.pendingClaimsAmount,
    required this.rejectedClaimsCount,
    required this.expiringPoliciesCount,
    required this.documentsCount,
  });

  final double totalCoverage;
  final double usedCoverage;
  final double remainingCoverage;
  final double approvedClaimsAmount;
  final double pendingClaimsAmount;
  final int rejectedClaimsCount;
  final int expiringPoliciesCount;
  final int documentsCount;

  double get usageRatio {
    if (totalCoverage <= 0) return 0;
    return (usedCoverage / totalCoverage).clamp(0, 1);
  }
}

class InsuranceInsight {
  const InsuranceInsight({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;
}

class InsuranceSeedData {
  const InsuranceSeedData({
    required this.policies,
    required this.claims,
    required this.documents,
  });

  final List<InsurancePolicy> policies;
  final List<InsuranceClaim> claims;
  final List<InsuranceDocument> documents;
}
