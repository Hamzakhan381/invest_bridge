import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';

void main() {
  group('Proposal model tests', () {
    test('toMap and fromMap round-trip accurately', () {
      final createdAt = DateTime(2024, 5, 1, 9, 0);
      final updatedAt = DateTime(2024, 5, 2, 10, 0);
      final proposal = Proposal(
        id: 'prop-1',
        entrepreneurId: 'ent-1',
        businessName: 'SolarFlow',
        tagline: 'Smart microgrid controller',
        industry: 'CleanTech',
        category: 'Energy',
        description: 'Hardware + SaaS microgrid controller',
        problemStatement: 'Grid instability wastes solar capacity.',
        solution: 'Edge inverter intelligence.',
        targetMarket: 'Commercial solar operators.',
        businessModel: 'Hardware + SaaS subscription',
        fundingRequired: 250000,
        currency: 'USD',
        businessStage: 'mvp',
        useOfFunds: 'Pilot deployments',
        status: 'published',
        businessLogoUrl: 'https://example.com/logo.png',
        proposalImageUrl: 'https://example.com/image.png',
        supportingDocumentUrls: const ['https://example.com/deck.pdf'],
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final map = proposal.toMap();
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['updatedAt'], isA<Timestamp>());

      final decoded = Proposal.fromMap(map, 'prop-1');
      expect(decoded.id, 'prop-1');
      expect(decoded.businessName, 'SolarFlow');
      expect(decoded.fundingRequired, 250000);
      expect(decoded.supportingDocumentUrls, ['https://example.com/deck.pdf']);
      expect(decoded.status, 'published');
      expect(decoded.createdAt, createdAt);
      expect(decoded.updatedAt, updatedAt);
    });

    test('copyWith updates specified fields immutably', () {
      final base = Proposal(
        id: 'prop-1',
        entrepreneurId: 'ent-1',
        businessName: 'SolarFlow',
        tagline: 'Smart grids',
        industry: 'CleanTech',
        category: 'Energy',
        description: 'Desc',
        problemStatement: 'Problem',
        solution: 'Solution',
        targetMarket: 'Market',
        businessModel: 'SaaS',
        fundingRequired: 100000,
        currency: 'USD',
        businessStage: 'idea',
        useOfFunds: 'R&D',
        status: 'draft',
        supportingDocumentUrls: const [],
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );

      final published = base.copyWith(status: 'published', fundingRequired: 150000);
      expect(published.status, 'published');
      expect(published.fundingRequired, 150000);
      expect(base.status, 'draft');
      expect(base.fundingRequired, 100000);
    });
  });
}
