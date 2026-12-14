import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing a user-submitted report about inappropriate content or users
/// 
/// Validates Requirements 23.1, 24.1:
/// - Requirement 23.1: Supports admin user management by tracking reported users
/// - Requirement 24.1: Supports admin proposal moderation by tracking reported proposals
/// - Requirement 25.1, 25.6: Stores report data with reporter, subject, reason, description, and status
class Report {
  /// Unique identifier for the report
  final String? id;

  /// User ID of the user who submitted the report
  final String reporterId;

  /// User ID of the reported user (null if reporting a proposal)
  final String? reportedUserId;

  /// Proposal ID of the reported proposal (null if reporting a user)
  final String? reportedProposalId;

  /// Reason for the report from predefined list
  final String reason;

  /// Optional description providing additional context (max 1000 characters)
  final String description;

  /// Status of the report: 'unresolved', 'resolved', or 'dismissed'
  final String status;

  /// Timestamp when the report was submitted
  final DateTime submittedAt;

  /// Timestamp when the report was resolved or dismissed (null if unresolved)
  final DateTime? resolvedAt;

  Report({
    this.id,
    required this.reporterId,
    this.reportedUserId,
    this.reportedProposalId,
    required this.reason,
    required this.description,
    required this.status,
    required this.submittedAt,
    this.resolvedAt,
  }) : assert(
          reportedUserId != null || reportedProposalId != null,
          'Either reportedUserId or reportedProposalId must be provided',
        ),
        assert(
          !(reportedUserId != null && reportedProposalId != null),
          'Cannot report both a user and a proposal in the same report',
        );

  /// Creates a Report from a Firestore document map
  factory Report.fromMap(Map<String, dynamic> map, String id) {
    return Report(
      id: id,
      reporterId: map['reporterId'] as String,
      reportedUserId: map['reportedUserId'] as String?,
      reportedProposalId: map['reportedProposalId'] as String?,
      reason: map['reason'] as String,
      description: map['description'] as String,
      status: map['status'] as String,
      submittedAt: (map['submittedAt'] as Timestamp).toDate(),
      resolvedAt: map['resolvedAt'] != null 
          ? (map['resolvedAt'] as Timestamp).toDate() 
          : null,
    );
  }

  /// Converts the Report to a Firestore document map
  Map<String, dynamic> toMap() {
    final localResolvedAt = resolvedAt; // Create local variable for null safety
    return {
      'reporterId': reporterId,
      'reportedUserId': reportedUserId,
      'reportedProposalId': reportedProposalId,
      'reason': reason,
      'description': description,
      'status': status,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'resolvedAt': localResolvedAt != null ? Timestamp.fromDate(localResolvedAt) : null,
    };
  }

  /// Creates a copy of this report with updated fields
  Report copyWith({
    String? id,
    String? reporterId,
    String? reportedUserId,
    String? reportedProposalId,
    String? reason,
    String? description,
    String? status,
    DateTime? submittedAt,
    DateTime? resolvedAt,
  }) {
    return Report(
      id: id ?? this.id,
      reporterId: reporterId ?? this.reporterId,
      reportedUserId: reportedUserId ?? this.reportedUserId,
      reportedProposalId: reportedProposalId ?? this.reportedProposalId,
      reason: reason ?? this.reason,
      description: description ?? this.description,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  /// Returns true if this report is about a user (not a proposal)
  bool get isUserReport => reportedUserId != null;

  /// Returns true if this report is about a proposal (not a user)
  bool get isProposalReport => reportedProposalId != null;

  /// Returns true if the report is unresolved
  bool get isUnresolved => status == 'unresolved';

  /// Returns true if the report is resolved
  bool get isResolved => status == 'resolved';

  /// Returns true if the report is dismissed
  bool get isDismissed => status == 'dismissed';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Report &&
        other.id == id &&
        other.reporterId == reporterId &&
        other.reportedUserId == reportedUserId &&
        other.reportedProposalId == reportedProposalId &&
        other.reason == reason &&
        other.description == description &&
        other.status == status &&
        other.submittedAt == submittedAt &&
        other.resolvedAt == resolvedAt;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        reporterId.hashCode ^
        reportedUserId.hashCode ^
        reportedProposalId.hashCode ^
        reason.hashCode ^
        description.hashCode ^
        status.hashCode ^
        submittedAt.hashCode ^
        resolvedAt.hashCode;
  }

  @override
  String toString() {
    return 'Report(id: $id, reporterId: $reporterId, reportedUserId: $reportedUserId, reportedProposalId: $reportedProposalId, reason: $reason, description: $description, status: $status, submittedAt: $submittedAt, resolvedAt: $resolvedAt)';
  }
}
