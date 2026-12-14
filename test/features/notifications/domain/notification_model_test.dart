import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/notifications/domain/notification_model.dart';

void main() {
  group('AppNotification model tests', () {
    test('toMap and fromMap round-trip accurately', () {
      final createdAt = DateTime(2024, 5, 1, 16, 0);
      final notification = AppNotification(
        id: 'notif-1',
        userId: 'ent-1',
        title: 'New Interest Request',
        body: 'An investor wants to connect.',
        type: 'interest_request',
        relatedId: 'prop-1',
        isRead: false,
        createdAt: createdAt,
      );

      final map = notification.toMap();
      expect(map['createdAt'], isA<Timestamp>());

      final decoded = AppNotification.fromMap(map, 'notif-1');
      expect(decoded.id, 'notif-1');
      expect(decoded.userId, 'ent-1');
      expect(decoded.type, 'interest_request');
      expect(decoded.relatedId, 'prop-1');
      expect(decoded.isRead, isFalse);
      expect(decoded.createdAt, createdAt);
    });

    test('copyWith marks notification read immutably', () {
      final notif = AppNotification(
        id: 'n1',
        userId: 'u1',
        title: 'Title',
        body: 'Body',
        type: 'new_message',
        isRead: false,
        createdAt: DateTime(2024, 5, 1),
      );
      final read = notif.copyWith(isRead: true);
      expect(read.isRead, isTrue);
      expect(notif.isRead, isFalse);
    });
  });
}
