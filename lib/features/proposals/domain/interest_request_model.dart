import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an interest request sent by an investor to an entrepreneur for a specific proposal.
/// 
/// An interest request is a formal expression of investment interest that includes
/// a personalized message and tracks the lifecycle status of the request.
/// 
/// **Requirements**: 12.1, 16.4, 17.1
class InterestRequest {
  /// Unique identifier for the interest request (Firestore document ID)
  final String? id;
  
  /// UID of the investor who submitted this interest request
  final String investorId;
  
  /// UID of the entrepreneur who owns the proposal
  final String entrepreneurId;
  
  /// ID of the proposal this interest request is for
  final String proposalId;
  
  /// Personalized message from the investor (max 500 characters)
  final String message;
  
  /// Current status: 'pending', 'accepted', 'rejected', 'withdrawn'
  final String status;
  
  /// Timestamp when the request was submitted
  final DateTime submittedAt;
  
  /// Timestamp when the entrepreneur responded to the request (accepted/rejected)
  /// Null if the request is still pending or was withdrawn
  final DateTime? respondedAt;

  InterestRequest({
    this.id,
    required this.investorId,
    required this.entrepreneurId,
    required this.proposalId,
    required this.message,
    required this.status,
    required this.submittedAt,
    this.respondedAt,
  });

  /// Creates an InterestRequest instance from a Firestore document map.
  /// 
  /// [map] - The map containing interest request data from Firestore
  /// [id] - The Firestore document ID
  factory InterestRequest.fromMap(Map<String, dynamic> map, String id) {
    return InterestRequest(
      id: id,
      investorId: map['investorId'] as String,
      entrepreneurId: map['entrepreneurId'] as String,
      proposalId: map['proposalId'] as String,
      message: map['message'] as String,
      status: map['status'] as String,
      submittedAt: (map['submittedAt'] as Timestamp).toDate(),
      respondedAt: map['respondedAt'] != null
          ? (map['respondedAt'] as Timestamp).toDate()
          : null,
    );
  }

  /// Converts the InterestRequest instance to a map for Firestore storage.
  /// 
  /// The ID field is excluded as it's stored as the document ID in Firestore.
  Map<String, dynamic> toMap() {
    return {
      'investorId': investorId,
      'entrepreneurId': entrepreneurId,
      'proposalId': proposalId,
      'message': message,
      'status': status,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'respondedAt': respondedAt != null ? Timestamp.fromDate(respondedAt!) : null,
    };
  }

  /// Creates a copy of this InterestRequest with the specified fields replaced.
  /// 
  /// This method enables immutable updates to interest request instances.
  InterestRequest copyWith({
    String? id,
    String? investorId,
    String? entrepreneurId,
    String? proposalId,
    String? message,
    String? status,
    DateTime? submittedAt,
    DateTime? respondedAt,
  }) {
    return InterestRequest(
      id: id ?? this.id,
      investorId: investorId ?? this.investorId,
      entrepreneurId: entrepreneurId ?? this.entrepreneurId,
      proposalId: proposalId ?? this.proposalId,
      message: message ?? this.message,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      respondedAt: respondedAt ?? this.respondedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is InterestRequest &&
        other.id == id &&
        other.investorId == investorId &&
        other.entrepreneurId == entrepreneurId &&
        other.proposalId == proposalId &&
        other.message == message &&
        other.status == status &&
        other.submittedAt == submittedAt &&
        other.respondedAt == respondedAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      investorId,
      entrepreneurId,
      proposalId,
      message,
      status,
      submittedAt,
      respondedAt,
    );
  }

  @override
  String toString() {
    return 'InterestRequest(id: $id, investorId: $investorId, proposalId: $proposalId, status: $status)';
  }
}
