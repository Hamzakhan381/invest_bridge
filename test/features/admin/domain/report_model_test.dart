import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/admin/domain/report_model.dart';

void main() {
  group('Report model tests', () {
    test('toMap and fromMap round-trip accurately', () {
      final submittedAt = DateTime(2024, 5, 1, 10, 0);
      final report = Report(
        id: 'rep-1',
        reporterId: 'inv-1',
        reportedProposalId: 'prop-1',
        reason: 'misleading',
        description: 'Claims contradict financials.',
        status: 'unresolved',
        submittedAt: submittedAt,
      );

      final map = report.toMap();
      expect(map['submittedAt'], isA<Timestamp>());
      expect(map['resolvedAt'], isNull);

      final decoded = Report.fromMap(map, 'rep-1');
      expect(decoded.id, 'rep-1');
      expect(decoded.reporterId, 'inv-1');
      expect(decoded.reportedProposalId, 'prop-1');
      expect(decoded.reportedUserId, isNull);
      expect(decoded.reason, 'misleading');
      expect(decoded.status, 'unresolved');
      expect(decoded.submittedAt, submittedAt);
    });

    test('enforces assertion that exactly one target ID is set', () {
      expect(
        () => Report(
          reporterId: 'inv-1',
          reason: 'spam',
          description: 'Invalid',
          status: 'unresolved',
          submittedAt: DateTime(2024, 5, 1),
        ),
        throwsAssertionError,
      );

      expect(
        () => Report(
          reporterId: 'inv-1',
          reportedUserId: 'ent-1',
          reportedProposalId: 'prop-1',
          reason: 'spam',
          description: 'Invalid',
          status: 'unresolved',
          submittedAt: DateTime(2024, 5, 1),
        ),
        throwsAssertionError,
      );
    });
  });
}
