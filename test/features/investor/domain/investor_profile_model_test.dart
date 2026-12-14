import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/investor/domain/investor_profile_model.dart';

void main() {
  group('InvestorProfile model tests', () {
    test('toMap and fromMap round-trip accurately', () {
      final updatedAt = DateTime(2024, 5, 1, 12, 30);
      final profile = InvestorProfile(
        userId: 'inv-1',
        displayName: 'Bob Investor',
        profilePhotoUrl: 'https://example.com/photo.jpg',
        bio: 'Seed investor focused on AI and climate.',
        investorType: 'angel',
        preferredIndustries: const ['Technology', 'CleanTech'],
        minInvestmentAmount: 10000,
        maxInvestmentAmount: 100000,
        currency: 'USD',
        updatedAt: updatedAt,
      );

      final map = profile.toMap();
      expect(map['updatedAt'], isA<Timestamp>());

      final decoded = InvestorProfile.fromMap(map);
      expect(decoded.userId, 'inv-1');
      expect(decoded.displayName, 'Bob Investor');
      expect(decoded.profilePhotoUrl, 'https://example.com/photo.jpg');
      expect(decoded.preferredIndustries, ['Technology', 'CleanTech']);
      expect(decoded.minInvestmentAmount, 10000);
      expect(decoded.maxInvestmentAmount, 100000);
      expect(decoded.currency, 'USD');
      expect(decoded.updatedAt, updatedAt);
    });

    test('copyWith creates updated copy without mutating original', () {
      final original = InvestorProfile(
        userId: 'inv-1',
        displayName: 'Bob Investor',
        bio: 'Bio',
        investorType: 'vc',
        preferredIndustries: const ['FinTech'],
        minInvestmentAmount: 50000,
        maxInvestmentAmount: 500000,
        currency: 'EUR',
        updatedAt: DateTime(2024, 5, 1),
      );

      final updated = original.copyWith(displayName: 'Bob V.', currency: 'USD');
      expect(updated.displayName, 'Bob V.');
      expect(updated.currency, 'USD');
      expect(original.displayName, 'Bob Investor');
      expect(original.currency, 'EUR');
    });
  });
}
