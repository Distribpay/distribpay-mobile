import 'package:flutter/foundation.dart';

@immutable
class AdminKycItem {
  final String userId;
  final String fullName;
  final String contact;
  final String status;
  final String submittedAt;
  final String docType;
  final String docNumber;
  final String docFrontUrl;
  final String docBackUrl;
  final String selfieUrl;

  const AdminKycItem({
    required this.userId,
    required this.fullName,
    required this.contact,
    required this.status,
    required this.submittedAt,
    required this.docType,
    required this.docNumber,
    required this.docFrontUrl,
    required this.docBackUrl,
    required this.selfieUrl,
  });

  factory AdminKycItem.fromJson(Map<String, dynamic> json) {
    final kycRaw = json['kyc'];
    final kyc = kycRaw is Map
        ? Map<String, dynamic>.from(kycRaw)
        : const <String, dynamic>{};

    return AdminKycItem(
      userId: (json['userId'] ?? json['user_id'] ?? '').toString().trim(),
      fullName: (json['full_name'] ?? json['fullName'] ?? '').toString().trim(),
      contact: (json['contact'] ?? '').toString().trim(),
      status: (json['status'] ?? '').toString().trim(),
      submittedAt: (kyc['submittedAt'] ?? '').toString().trim(),
      docType: (kyc['doc_type'] ?? '').toString().trim(),
      docNumber: (kyc['doc_number'] ?? '').toString().trim(),
      docFrontUrl: (kyc['doc_front_url'] ?? '').toString().trim(),
      docBackUrl: (kyc['doc_back_url'] ?? '').toString().trim(),
      selfieUrl: (kyc['selfie_url'] ?? '').toString().trim(),
    );
  }

  String get prettyName => fullName.isEmpty ? 'Sans nom' : fullName;

  String get prettyDocLabel {
    switch (docType.toUpperCase()) {
      case 'CIB':
        return 'Carte biométrique';
      case 'CNI':
        return 'CNI';
      case 'CPI':
        return 'CPI';
      case 'PASSPORT':
        return 'Passeport';
      case 'PERMIS':
        return 'Permis';
      default:
        return docType.isEmpty ? '-' : docType;
    }
  }
}
