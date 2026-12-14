import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/admin/data/admin_repository.dart';
import 'package:invest_bridge/features/admin/domain/report_model.dart';
import 'package:invest_bridge/features/auth/data/auth_repository.dart';
import 'package:invest_bridge/features/entrepreneur/data/entrepreneur_repository.dart';
import 'package:invest_bridge/features/investor/data/investor_repository.dart';
import 'package:invest_bridge/features/messaging/data/messaging_repository.dart';
import 'package:invest_bridge/features/messaging/domain/message_model.dart';
import 'package:invest_bridge/features/notifications/data/notification_repository.dart';
import 'package:invest_bridge/features/proposals/data/proposal_repository.dart';
import 'package:invest_bridge/features/proposals/domain/interest_request_model.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';
import 'package:mockito/mockito.dart';

class _MockStorage extends Mock implements FirebaseStorage {}

class _MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

void main() {
  group('End-to-End Integration Flows (FakeFirebaseFirestore)', () {
    late FakeFirebaseFirestore firestore;
    late AuthRepository authRepo;
    late EntrepreneurRepository entrepreneurRepo;
    late InvestorRepository investorRepo;
    late ProposalRepository proposalRepo;
    late MessagingRepository messagingRepo;
    late NotificationRepository notificationRepo;
    late AdminRepository adminRepo;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      final mockStorage = _MockStorage();
      final mockAuth = MockFirebaseAuth();
      authRepo = AuthRepository(firestore: firestore, firebaseAuth: mockAuth);
      entrepreneurRepo =
          EntrepreneurRepository(firestore: firestore, storage: mockStorage);
      investorRepo =
          InvestorRepository(firestore: firestore, storage: mockStorage);
      proposalRepo = ProposalRepository(firestore, mockStorage);
      messagingRepo = MessagingRepository(firestore);
      notificationRepo = NotificationRepository(
        firestore: firestore,
        messaging: _MockFirebaseMessaging(),
      );
      adminRepo = AdminRepository(firestore: firestore);
    });

    test(
        'Full investor-entrepreneur journey: registration -> proposal -> interest -> conversation -> chat -> notifications',
        () async {
      // 1. Register users in Firestore
      await authRepo.createUserDocument(
        uid: 'ent-1',
        fullName: 'Alice Founder',
        email: 'alice@example.com',
        role: 'entrepreneur',
      );
      await authRepo.createUserDocument(
        uid: 'inv-1',
        fullName: 'Bob Investor',
        email: 'bob@example.com',
        role: 'investor',
      );

      // 2. Entrepreneur creates & publishes a proposal
      final proposalId = await proposalRepo.createProposal(
        Proposal(
          entrepreneurId: 'ent-1',
          businessName: 'SolarFlow',
          tagline: 'AI microgrids',
          industry: 'CleanTech',
          category: 'Energy',
          description: 'Microgrid orchestration.',
          problemStatement: 'Grid losses.',
          solution: 'Smart inverters.',
          targetMarket: 'Factories.',
          businessModel: 'SaaS + Hardware.',
          fundingRequired: 200000,
          currency: 'USD',
          businessStage: 'mvp',
          useOfFunds: 'Pilot rollout.',
          status: 'published',
          supportingDocumentUrls: const [],
          createdAt: DateTime(2024, 5, 1),
          updatedAt: DateTime(2024, 5, 1),
        ),
      );

      // 3. Investor sends interest request -> verifies duplicate guard & entrepreneur notification
      final reqId = await investorRepo.sendInterestRequest(
        InterestRequest(
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: proposalId,
          message: 'Excited about SolarFlow!',
          status: 'pending',
          submittedAt: DateTime(2024, 5, 2),
        ),
      );
      final existing = await investorRepo.getExistingRequest('inv-1', proposalId);
      expect(existing, isNotNull);
      expect(existing!.id, reqId);

      final entNotifs =
          await notificationRepo.watchNotifications('ent-1').first;
      expect(entNotifs.any((n) => n.type == 'interest_request'), isTrue);

      // 4. Entrepreneur accepts request -> conversation + investor notification created
      await entrepreneurRepo.acceptInterestRequest(reqId);

      final updatedReq =
          await firestore.collection('interestRequests').doc(reqId).get();
      expect(updatedReq.data()?['status'], 'accepted');

      final invConvs = await messagingRepo.watchConversations('inv-1').first;
      expect(invConvs.length, 1);
      final convId = invConvs.first.id!;

      final invNotifsAfterAccept =
          await notificationRepo.watchNotifications('inv-1').first;
      expect(
        invNotifsAfterAccept.any((n) => n.type == 'request_accepted'),
        isTrue,
      );

      // 5. Investor sends chat message -> unread count incremented & new_message notification created
      await messagingRepo.sendMessage(
        convId,
        Message(
          conversationId: convId,
          senderId: 'inv-1',
          text: 'Let us meet this week.',
          timestamp: DateTime(2024, 5, 3),
          readStatus: const {'inv-1': true},
        ),
      );

      final messages = await messagingRepo.watchMessages(convId).first;
      expect(messages.length, 1);
      expect(messages.first.text, 'Let us meet this week.');

      final entNotifsAfterMsg =
          await notificationRepo.watchNotifications('ent-1').first;
      expect(
        entNotifsAfterMsg.any((n) => n.type == 'new_message'),
        isTrue,
      );

      await messagingRepo.markMessagesAsRead(convId, 'ent-1');
      final unreadAfterRead =
          await messagingRepo.getUnreadMessageCount(convId, 'ent-1');
      expect(unreadAfterRead, 0);
    });

    test(
        'Admin moderation flow: report submission -> resolution -> block user -> remove proposal -> stats',
        () async {
      await authRepo.createUserDocument(
        uid: 'ent-1',
        fullName: 'Spam Founder',
        email: 'spam@example.com',
        role: 'entrepreneur',
      );
      await authRepo.createUserDocument(
        uid: 'inv-1',
        fullName: 'Reporter Investor',
        email: 'reporter@example.com',
        role: 'investor',
      );
      final proposalId = await proposalRepo.createProposal(
        Proposal(
          entrepreneurId: 'ent-1',
          businessName: 'Suspicious Startup',
          tagline: 'Too good to be true',
          industry: 'Finance',
          category: 'Other',
          description: 'Desc',
          problemStatement: 'Prob',
          solution: 'Sol',
          targetMarket: 'Market',
          businessModel: 'Model',
          fundingRequired: 500000,
          currency: 'USD',
          businessStage: 'idea',
          useOfFunds: 'Ops',
          status: 'published',
          supportingDocumentUrls: const [],
          createdAt: DateTime(2024, 5, 1),
          updatedAt: DateTime(2024, 5, 1),
        ),
      );

      await adminRepo.submitReport(
        Report(
          reporterId: 'inv-1',
          reportedProposalId: proposalId,
          reason: 'fraud',
          description: 'Suspicious metrics',
          status: 'unresolved',
          submittedAt: DateTime(2024, 5, 2),
        ),
      );

      final initialStats = await adminRepo.getPlatformStatistics();
      expect(initialStats['users'], 2);
      expect(initialStats['proposals'], 1);
      expect(initialStats['unresolvedReports'], 1);

      final reports = await adminRepo.getAllReports();
      expect(reports.length, 1);

      await adminRepo.resolveReport(reports.first.id!);
      await adminRepo.removeProposal(proposalId);
      await adminRepo.blockUser('ent-1');

      final updatedStats = await adminRepo.getPlatformStatistics();
      expect(updatedStats['proposals'], 0);
      expect(updatedStats['unresolvedReports'], 0);

      final blockedEnt = await authRepo.getUserDocument('ent-1');
      expect(blockedEnt?.accountStatus, 'blocked');
    });
  });
}
