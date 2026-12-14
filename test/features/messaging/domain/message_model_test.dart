import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/messaging/domain/message_model.dart';

void main() {
  group('Message model tests', () {
    test('toMap and fromMap round-trip accurately', () {
      final ts = DateTime(2024, 5, 1, 14, 15);
      final message = Message(
        id: 'msg-1',
        conversationId: 'conv-1',
        senderId: 'inv-1',
        text: 'Can we meet on Friday?',
        timestamp: ts,
        readStatus: const {'inv-1': true, 'ent-1': false},
      );

      final map = message.toMap();
      expect(map['timestamp'], isA<Timestamp>());
      expect(map.containsKey('conversationId'), isFalse);

      final decoded = Message.fromMap(map, 'msg-1', 'conv-1');
      expect(decoded.id, 'msg-1');
      expect(decoded.conversationId, 'conv-1');
      expect(decoded.senderId, 'inv-1');
      expect(decoded.text, 'Can we meet on Friday?');
      expect(decoded.timestamp, ts);
      expect(decoded.readStatus['ent-1'], isFalse);
    });

    test('copyWith updates readStatus without mutating original', () {
      final message = Message(
        id: 'msg-1',
        conversationId: 'conv-1',
        senderId: 'inv-1',
        text: 'Hi',
        timestamp: DateTime(2024, 5, 1),
        readStatus: const {'inv-1': true, 'ent-1': false},
      );
      final read = message.copyWith(
        readStatus: const {'inv-1': true, 'ent-1': true},
      );
      expect(read.readStatus['ent-1'], isTrue);
      expect(message.readStatus['ent-1'], isFalse);
    });
  });
}
