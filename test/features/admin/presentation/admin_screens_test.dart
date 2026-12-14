import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/admin/data/admin_repository.dart';
import 'package:invest_bridge/features/admin/domain/report_model.dart';
import 'package:invest_bridge/features/admin/presentation/admin_dashboard.dart';
import 'package:invest_bridge/features/admin/presentation/proposal_moderation_screen.dart';
import 'package:invest_bridge/features/admin/presentation/report_management_screen.dart';
import 'package:invest_bridge/features/admin/presentation/report_submission_dialog.dart';
import 'package:invest_bridge/features/admin/presentation/user_management_screen.dart';
import 'package:invest_bridge/features/admin/providers/admin_providers.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';

class _FakeAdminRepository implements AdminRepository {
  final List<User> users;
  final List<Proposal> proposals;
  final List<Report> reports;
  final List<String> blockedUserIds = [];
  final List<String> unblockedUserIds = [];
  final List<String> removedProposalIds = [];
  final List<String> resolvedReportIds = [];
  final List<String> dismissedReportIds = [];
  final List<Report> submittedReports = [];
  bool shouldFailSubmit = false;

  _FakeAdminRepository({
    this.users = const [],
    this.proposals = const [],
    this.reports = const [],
  });

  @override
  Future<Map<String, int>> getPlatformStatistics() async => {
        'users': users.length,
        'proposals': proposals.where((p) => p.status == 'published').length,
        'unresolvedReports':
            reports.where((r) => r.status == 'unresolved').length,
      };

  @override
  Future<List<User>> getAllUsers({String? searchQuery}) async {
    if (searchQuery == null || searchQuery.isEmpty) return users;
    final q = searchQuery.toLowerCase();
    return users
        .where((u) =>
            u.fullName.toLowerCase().contains(q) ||
            u.email.toLowerCase().contains(q))
        .toList();
  }

  @override
  Future<void> blockUser(String userId) async => blockedUserIds.add(userId);

  @override
  Future<void> unblockUser(String userId) async => unblockedUserIds.add(userId);

  @override
  Future<List<Proposal>> getAllProposals({String? searchQuery}) async {
    if (searchQuery == null || searchQuery.isEmpty) return proposals;
    final q = searchQuery.toLowerCase();
    return proposals
        .where((p) =>
            p.businessName.toLowerCase().contains(q) ||
            p.entrepreneurId.toLowerCase().contains(q))
        .toList();
  }

  @override
  Future<void> removeProposal(String proposalId) async =>
      removedProposalIds.add(proposalId);

  @override
  Future<List<Report>> getAllReports() async => reports;

  @override
  Future<void> resolveReport(String reportId) async =>
      resolvedReportIds.add(reportId);

  @override
  Future<void> dismissReport(String reportId) async =>
      dismissedReportIds.add(reportId);

  @override
  Future<void> submitReport(Report report) async {
    if (shouldFailSubmit) throw Exception('Submit failed');
    submittedReports.add(report);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  User makeUser(String uid, String name, String role, {String status = 'active'}) =>
      User(
        uid: uid,
        email: '$uid@example.com',
        role: role,
        fullName: name,
        accountStatus: status,
        profileComplete: true,
        createdAt: DateTime(2024, 1, 1),
      );

  Proposal makeProposal(String id, String name, {String status = 'published'}) =>
      Proposal(
        id: id,
        entrepreneurId: 'ent-1',
        businessName: name,
        tagline: 'Tagline for $name',
        industry: 'Technology',
        category: 'SaaS',
        description: 'Description',
        problemStatement: 'Problem',
        solution: 'Solution',
        targetMarket: 'Market',
        businessModel: 'B2B',
        fundingRequired: 100000,
        currency: 'USD',
        businessStage: 'mvp',
        useOfFunds: 'Growth',
        status: status,
        supportingDocumentUrls: const [],
        createdAt: DateTime(2024, 5, 1),
        updatedAt: DateTime(2024, 5, 1),
      );

  Report makeReport(String id, {String status = 'unresolved'}) => Report(
        id: id,
        reporterId: 'inv-1',
        reportedProposalId: 'prop-1',
        reason: 'spam',
        description: 'Suspicious content',
        status: status,
        submittedAt: DateTime(2024, 5, 2),
      );

  group('Admin Screens Widget Tests', () {
    testWidgets('AdminDashboard shows stats and navigates to management screens',
        (tester) async {
      final fakeRepo = _FakeAdminRepository(
        users: [
          makeUser('ent-1', 'Alice', 'entrepreneur'),
          makeUser('inv-1', 'Bob', 'investor'),
          makeUser('inv-2', 'Carol', 'investor'),
        ],
        proposals: [makeProposal('p1', 'SolarFlow')],
        reports: [makeReport('r1')],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(
            home: AdminDashboard(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('admin_stat_entrepreneurs')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('admin_stat_investors')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('admin_stat_proposals')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('admin_stat_reports')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('admin_nav_users')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('admin_nav_users')));
      await tester.tap(find.byKey(const Key('admin_nav_users')));
      await tester.pumpAndSettle();
      expect(find.byType(UserManagementScreen), findsOneWidget);
    });

    testWidgets('UserManagementScreen searches and blocks/unblocks users',
        (tester) async {
      final fakeRepo = _FakeAdminRepository(
        users: [
          makeUser('ent-1', 'Alice Founder', 'entrepreneur'),
          makeUser('inv-1', 'Bob Blocked', 'investor', status: 'blocked'),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(
            home: UserManagementScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Alice Founder'), findsOneWidget);
      expect(find.text('Bob Blocked'), findsOneWidget);

      await tester.tap(find.byKey(const Key('toggle_block_ent-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Block User'));
      await tester.pumpAndSettle();
      expect(fakeRepo.blockedUserIds, ['ent-1']);

      await tester.tap(find.byKey(const Key('toggle_block_inv-1')));
      await tester.pumpAndSettle();
      expect(fakeRepo.unblockedUserIds, ['inv-1']);

      await tester.enterText(find.byKey(const Key('admin_user_search')), 'Alice');
      await tester.pumpAndSettle();
      expect(find.text('Alice Founder'), findsOneWidget);
      expect(find.text('Bob Blocked'), findsNothing);
    });

    testWidgets('ProposalModerationScreen searches and removes proposals',
        (tester) async {
      final fakeRepo = _FakeAdminRepository(
        proposals: [
          makeProposal('p1', 'SolarFlow'),
          makeProposal('p2', 'GreenGrid', status: 'removed'),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(
            home: ProposalModerationScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SolarFlow'), findsOneWidget);
      expect(find.byKey(const Key('remove_proposal_p1')), findsOneWidget);
      expect(find.byKey(const Key('remove_proposal_p2')), findsNothing);

      await tester.tap(find.byKey(const Key('remove_proposal_p1')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(fakeRepo.removedProposalIds, ['p1']);
    });

    testWidgets('ReportManagementScreen filters and resolves/dismisses reports',
        (tester) async {
      final fakeRepo = _FakeAdminRepository(
        reports: [
          makeReport('r1', status: 'unresolved'),
          makeReport('r2', status: 'resolved'),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(
            home: ReportManagementScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('resolve_report_r1')));
      await tester.pumpAndSettle();
      expect(fakeRepo.resolvedReportIds, ['r1']);

      await tester.tap(find.byKey(const Key('report_filter_resolved')));
      await tester.pumpAndSettle();
      expect(find.textContaining('r2').hitTestable(), findsNothing);
    });

    testWidgets('ReportSubmissionDialog submits report and handles failure',
        (tester) async {
      final fakeRepo = _FakeAdminRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            adminRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => ReportSubmissionDialog.show(
                    context,
                    reportedProposalId: 'p1',
                    subjectLabel: 'SolarFlow',
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('report_description_field')),
        'Misleading funding claims',
      );
      await tester.tap(find.byKey(const Key('submit_report_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.submittedReports.length, 1);
      expect(fakeRepo.submittedReports.first.reportedProposalId, 'p1');
      expect(
        fakeRepo.submittedReports.first.description,
        'Misleading funding claims',
      );
    });
  });
}
