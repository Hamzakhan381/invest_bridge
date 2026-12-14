import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/proposals/domain/interest_request_model.dart';

void main() {
  group('InterestRequest Model', () {
    final testSubmittedAt = DateTime(2024, 1, 15, 10, 30);
    final testRespondedAt = DateTime(2024, 1, 15, 11, 45);

    test('fromMap creates valid InterestRequest from Firestore data', () {
      final map = {
        'investorId': 'investor123',
        'entrepreneurId': 'entrepreneur456',
        'proposalId': 'proposal789',
        'message': 'I am interested in your proposal',
        'status': 'pending',
        'submittedAt': Timestamp.fromDate(testSubmittedAt),
        'respondedAt': null,
      };

      final request = InterestRequest.fromMap(map, 'request001');

      expect(request.id, 'request001');
      expect(request.investorId, 'investor123');
      expect(request.entrepreneurId, 'entrepreneur456');
      expect(request.proposalId, 'proposal789');
      expect(request.message, 'I am interested in your proposal');
      expect(request.status, 'pending');
      expect(request.submittedAt, testSubmittedAt);
      expect(request.respondedAt, isNull);
    });

    test('fromMap handles optional respondedAt correctly', () {
      final map = {
        'investorId': 'investor123',
        'entrepreneurId': 'entrepreneur456',
        'proposalId': 'proposal789',
        'message': 'I am interested in your proposal',
        'status': 'accepted',
        'submittedAt': Timestamp.fromDate(testSubmittedAt),
        'respondedAt': Timestamp.fromDate(testRespondedAt),
      };

      final request = InterestRequest.fromMap(map, 'request002');

      expect(request.status, 'accepted');
      expect(request.respondedAt, testRespondedAt);
    });

    test('toMap converts InterestRequest to Firestore-compatible map', () {
      final request = InterestRequest(
        id: 'request001',
        investorId: 'investor123',
        entrepreneurId: 'entrepreneur456',
        proposalId: 'proposal789',
        message: 'I am interested in your proposal',
        status: 'pending',
        submittedAt: testSubmittedAt,
        respondedAt: null,
      );

      final map = request.toMap();

      expect(map['investorId'], 'investor123');
      expect(map['entrepreneurId'], 'entrepreneur456');
      expect(map['proposalId'], 'proposal789');
      expect(map['message'], 'I am interested in your proposal');
      expect(map['status'], 'pending');
      expect((map['submittedAt'] as Timestamp).toDate(), testSubmittedAt);
      expect(map['respondedAt'], isNull);
      expect(map.containsKey('id'), false);
    });

    test('copyWith creates new instance with updated fields', () {
      final original = InterestRequest(
        id: 'request001',
        investorId: 'investor123',
        entrepreneurId: 'entrepreneur456',
        proposalId: 'proposal789',
        message: 'I am interested in your proposal',
        status: 'pending',
        submittedAt: testSubmittedAt,
        respondedAt: null,
      );

      final updated = original.copyWith(
        status: 'accepted',
        respondedAt: testRespondedAt,
      );

      expect(updated.id, 'request001');
      expect(updated.status, 'accepted');
      expect(updated.respondedAt, testRespondedAt);
      expect(updated.investorId, 'investor123');
      expect(updated.message, 'I am interested in your proposal');
    });

    test('equality operator compares all fields correctly', () {
      final request1 = InterestRequest(
        id: 'request001',
        investorId: 'investor123',
        entrepreneurId: 'entrepreneur456',
        proposalId: 'proposal789',
        message: 'I am interested in your proposal',
        status: 'pending',
        submittedAt: testSubmittedAt,
        respondedAt: null,
      );

      final request2 = InterestRequest(
        id: 'request001',
        investorId: 'investor123',
        entrepreneurId: 'entrepreneur456',
        proposalId: 'proposal789',
        message: 'I am interested in your proposal',
        status: 'pending',
        submittedAt: testSubmittedAt,
        respondedAt: null,
      );

      final request3 = request1.copyWith(status: 'accepted');

      expect(request1, equals(request2));
      expect(request1, isNot(equals(request3)));
    });

    test('hashCode is consistent with equality', () {
      final request1 = InterestRequest(
        id: 'request001',
        investorId: 'investor123',
        entrepreneurId: 'entrepreneur456',
        proposalId: 'proposal789',
        message: 'I am interested in your proposal',
        status: 'pending',
        submittedAt: testSubmittedAt,
        respondedAt: null,
      );

      final request2 = InterestRequest(
        id: 'request001',
        investorId: 'investor123',
        entrepreneurId: 'entrepreneur456',
        proposalId: 'proposal789',
        message: 'I am interested in your proposal',
        status: 'pending',
        submittedAt: testSubmittedAt,
        respondedAt: null,
      );

      expect(request1.hashCode, equals(request2.hashCode));
    });

    test('toString provides readable representation', () {
      final request = InterestRequest(
        id: 'request001',
        investorId: 'investor123',
        entrepreneurId: 'entrepreneur456',
        proposalId: 'proposal789',
        message: 'I am interested in your proposal',
        status: 'pending',
        submittedAt: testSubmittedAt,
        respondedAt: null,
      );

      final str = request.toString();

      expect(str, contains('request001'));
      expect(str, contains('investor123'));
      expect(str, contains('proposal789'));
      expect(str, contains('pending'));
    });
  });
}
