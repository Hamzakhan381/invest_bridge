import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/messaging/domain/conversation_model.dart';

void main() {
  group('Conversation model tests', () {
    test('toMap and fromMap round-trip accurately', () {
      final createdAt = DateTime(2024, 5, 1, 8, 0);
      final lastTs = DateTime(2024, 5, 1, 9, 30);
      final conv = Conversation(
        id: 'conv-1',
        participantIds: const ['ent-1', 'inv-1'],
        proposalId: 'prop-1',
        lastMessageText: 'Hello founder!',
        lastMessageTimestamp: lastTs,
        unreadCounts: const {'ent-1': 1, 'inv-1': 0},
        createdAt: createdAt,
      );

      final map = conv.toMap();
      expect(map['lastMessageTimestamp'], isA<Timestamp>());
      expect(map['createdAt'], isA<Timestamp>());

      final decoded = Conversation.fromMap(map, 'conv-1');
      expect(decoded.id, 'conv-1');
      expect(decoded.participantIds, ['ent-1', 'inv-1']);
      expect(decoded.proposalId, 'prop-1');
      expect(decoded.lastMessageText, 'Hello founder!');
      expect(decoded.unreadCounts['ent-1'], 1);
      expect(decoded.lastMessageTimestamp, lastTs);
    });

    test('copyWith updates fields without mutating original', () {
      final conv = Conversation(
        id: 'conv-1',
        participantIds: const ['ent-1', 'inv-1'],
        proposalId: 'prop-1',
        lastMessageText: 'Old',
        lastMessageTimestamp: DateTime(2024, 5, 1),
        unreadCounts: const {'ent-1': 0, 'inv-1': 0},
        createdAt: DateTime(2024, 5, 1),
      );
      final updated = conv.copyWith(lastMessageText: 'New');
      expect(updated.lastMessageText, 'New');
      expect(conv.lastMessageText, 'Old');
    });
  });
}
