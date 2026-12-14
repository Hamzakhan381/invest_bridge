import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a business proposal created by an entrepreneur.
/// 
/// A proposal contains all details about a business opportunity including
/// funding requirements, business description, and supporting media.
/// 
/// **Requirements**: 9.1, 9.6, 14.1, 15.1
class Proposal {
  /// Unique identifier for the proposal (Firestore document ID)
  final String? id;
  
  /// UID of the entrepreneur who created this proposal
  final String entrepreneurId;
  
  /// Name of the business (max 200 characters)
  final String businessName;
  
  /// Brief tagline describing the business (max 100 characters)
  final String tagline;
  
  /// Industry classification of the business
  final String industry;
  
  /// Category classification within the industry
  final String category;
  
  /// Detailed description of the business (max 2000 characters)
  final String description;
  
  /// Description of the problem being addressed (max 1000 characters)
  final String problemStatement;
  
  /// Description of the proposed solution (max 1000 characters)
  final String solution;
  
  /// Description of the target market (max 1000 characters)
  final String targetMarket;
  
  /// Description of the business model (max 1000 characters)
  final String businessModel;
  
  /// Amount of funding required (greater than 0, up to 999,999,999.99)
  final double fundingRequired;
  
  /// Currency code (e.g., USD, EUR, GBP)
  final String currency;
  
  /// Current stage of the business: 'idea', 'prototype', 'mvp', 'early_revenue', 'growth'
  final String businessStage;
  
  /// Description of how funds will be used (max 1000 characters)
  final String useOfFunds;
  
  /// Publication status: 'draft', 'published', 'closed', 'removed'
  final String status;
  
  /// URL of the business logo image (optional, max 10 MB, JPEG/PNG/WebP)
  final String? businessLogoUrl;
  
  /// URL of the main proposal image (optional, max 10 MB, JPEG/PNG/WebP)
  final String? proposalImageUrl;
  
  /// List of URLs for supporting documents (max 5 documents, each max 10 MB, PDF/DOCX)
  final List<String> supportingDocumentUrls;
  
  /// Timestamp when the proposal was created
  final DateTime createdAt;
  
  /// Timestamp when the proposal was last updated
  final DateTime updatedAt;

  Proposal({
    this.id,
    required this.entrepreneurId,
    required this.businessName,
    required this.tagline,
    required this.industry,
    required this.category,
    required this.description,
    required this.problemStatement,
    required this.solution,
    required this.targetMarket,
    required this.businessModel,
    required this.fundingRequired,
    required this.currency,
    required this.businessStage,
    required this.useOfFunds,
    required this.status,
    this.businessLogoUrl,
    this.proposalImageUrl,
    required this.supportingDocumentUrls,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a Proposal instance from a Firestore document map.
  /// 
  /// [map] - The map containing proposal data from Firestore
  /// [id] - The Firestore document ID
  factory Proposal.fromMap(Map<String, dynamic> map, String id) {
    return Proposal(
      id: id,
      entrepreneurId: map['entrepreneurId'] as String,
      businessName: map['businessName'] as String,
      tagline: map['tagline'] as String,
      industry: map['industry'] as String,
      category: map['category'] as String,
      description: map['description'] as String,
      problemStatement: map['problemStatement'] as String,
      solution: map['solution'] as String,
      targetMarket: map['targetMarket'] as String,
      businessModel: map['businessModel'] as String,
      fundingRequired: (map['fundingRequired'] as num).toDouble(),
      currency: map['currency'] as String,
      businessStage: map['businessStage'] as String,
      useOfFunds: map['useOfFunds'] as String,
      status: map['status'] as String,
      businessLogoUrl: map['businessLogoUrl'] as String?,
      proposalImageUrl: map['proposalImageUrl'] as String?,
      supportingDocumentUrls: List<String>.from(map['supportingDocumentUrls'] as List? ?? []),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }

  /// Converts the Proposal instance to a map for Firestore storage.
  /// 
  /// The ID field is excluded as it's stored as the document ID in Firestore.
  Map<String, dynamic> toMap() {
    return {
      'entrepreneurId': entrepreneurId,
      'businessName': businessName,
      'tagline': tagline,
      'industry': industry,
      'category': category,
      'description': description,
      'problemStatement': problemStatement,
      'solution': solution,
      'targetMarket': targetMarket,
      'businessModel': businessModel,
      'fundingRequired': fundingRequired,
      'currency': currency,
      'businessStage': businessStage,
      'useOfFunds': useOfFunds,
      'status': status,
      'businessLogoUrl': businessLogoUrl,
      'proposalImageUrl': proposalImageUrl,
      'supportingDocumentUrls': supportingDocumentUrls,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Creates a copy of this Proposal with the specified fields replaced.
  /// 
  /// This method enables immutable updates to proposal instances.
  Proposal copyWith({
    String? id,
    String? entrepreneurId,
    String? businessName,
    String? tagline,
    String? industry,
    String? category,
    String? description,
    String? problemStatement,
    String? solution,
    String? targetMarket,
    String? businessModel,
    double? fundingRequired,
    String? currency,
    String? businessStage,
    String? useOfFunds,
    String? status,
    String? businessLogoUrl,
    String? proposalImageUrl,
    List<String>? supportingDocumentUrls,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Proposal(
      id: id ?? this.id,
      entrepreneurId: entrepreneurId ?? this.entrepreneurId,
      businessName: businessName ?? this.businessName,
      tagline: tagline ?? this.tagline,
      industry: industry ?? this.industry,
      category: category ?? this.category,
      description: description ?? this.description,
      problemStatement: problemStatement ?? this.problemStatement,
      solution: solution ?? this.solution,
      targetMarket: targetMarket ?? this.targetMarket,
      businessModel: businessModel ?? this.businessModel,
      fundingRequired: fundingRequired ?? this.fundingRequired,
      currency: currency ?? this.currency,
      businessStage: businessStage ?? this.businessStage,
      useOfFunds: useOfFunds ?? this.useOfFunds,
      status: status ?? this.status,
      businessLogoUrl: businessLogoUrl ?? this.businessLogoUrl,
      proposalImageUrl: proposalImageUrl ?? this.proposalImageUrl,
      supportingDocumentUrls: supportingDocumentUrls ?? this.supportingDocumentUrls,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Proposal &&
        other.id == id &&
        other.entrepreneurId == entrepreneurId &&
        other.businessName == businessName &&
        other.tagline == tagline &&
        other.industry == industry &&
        other.category == category &&
        other.description == description &&
        other.problemStatement == problemStatement &&
        other.solution == solution &&
        other.targetMarket == targetMarket &&
        other.businessModel == businessModel &&
        other.fundingRequired == fundingRequired &&
        other.currency == currency &&
        other.businessStage == businessStage &&
        other.useOfFunds == useOfFunds &&
        other.status == status &&
        other.businessLogoUrl == businessLogoUrl &&
        other.proposalImageUrl == proposalImageUrl &&
        _listEquals(other.supportingDocumentUrls, supportingDocumentUrls) &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return Object.hashAll([
      id,
      entrepreneurId,
      businessName,
      tagline,
      industry,
      category,
      description,
      problemStatement,
      solution,
      targetMarket,
      businessModel,
      fundingRequired,
      currency,
      businessStage,
      useOfFunds,
      status,
      businessLogoUrl,
      proposalImageUrl,
      Object.hashAll(supportingDocumentUrls),
      createdAt,
      updatedAt,
    ]);
  }

  @override
  String toString() {
    return 'Proposal(id: $id, businessName: $businessName, entrepreneurId: $entrepreneurId, status: $status)';
  }

  /// Helper method to compare two lists for equality
  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
