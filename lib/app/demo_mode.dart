import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/admin/data/admin_repository.dart';
import '../features/admin/domain/report_model.dart';
import '../features/admin/providers/admin_providers.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/auth_service.dart';
import '../features/auth/domain/user_model.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/entrepreneur/data/entrepreneur_repository.dart';
import '../features/entrepreneur/domain/entrepreneur_profile_model.dart';
import '../features/entrepreneur/providers/entrepreneur_providers.dart';
import '../features/investor/data/investor_repository.dart';
import '../features/investor/domain/investor_profile_model.dart';
import '../features/investor/providers/investor_providers.dart';
import '../features/messaging/data/messaging_repository.dart';
import '../features/messaging/domain/conversation_model.dart';
import '../features/messaging/domain/message_model.dart';
import '../features/messaging/providers/messaging_providers.dart';
import '../features/notifications/data/fcm_service.dart';
import '../features/notifications/data/notification_repository.dart';
import '../features/notifications/domain/notification_model.dart';
import '../features/notifications/providers/notification_providers.dart';
import '../features/proposals/data/proposal_repository.dart';
import '../features/proposals/domain/interest_request_model.dart';
import '../features/proposals/domain/proposal_model.dart';
import '../features/proposals/providers/proposal_providers.dart';
import '../shared/utils/constants.dart';
import 'providers.dart';
import 'router.dart';

/// In-memory stateful store backing offline demo mode when Firebase is not configured.
class DemoStore {
  static const String demoPassword = 'password123';

  final _authController = StreamController<firebase_auth.User?>.broadcast();
  final _proposalsController = StreamController<void>.broadcast();
  final _requestsController = StreamController<void>.broadcast();
  final _conversationsController = StreamController<void>.broadcast();
  final _messagesController = StreamController<void>.broadcast();
  final _notificationsController = StreamController<void>.broadcast();
  final _profilesController = StreamController<void>.broadcast();

  final Map<String, User> users = {};
  final Map<String, String> passwords = {};
  final Map<String, EntrepreneurProfile> entrepreneurProfiles = {};
  final Map<String, InvestorProfile> investorProfiles = {};
  final Map<String, Proposal> proposals = {};
  final Map<String, InterestRequest> interestRequests = {};
  final Map<String, Conversation> conversations = {};
  final Map<String, List<Message>> messagesByConversation = {};
  final Map<String, AppNotification> notifications = {};
  final Map<String, Report> reports = {};

  int _idCounter = 100;
  firebase_auth.User? _currentFirebaseUser;

  DemoStore() {
    _seedInitialData();
  }

  String nextId(String prefix) {
    _idCounter++;
    return '$prefix-$_idCounter';
  }

  firebase_auth.User? get currentFirebaseUser => _currentFirebaseUser;
  Stream<firebase_auth.User?> get authStream => _authController.stream;

  void setCurrentUser(User? user) {
    _currentFirebaseUser = user == null ? null : _DemoFirebaseUser(user);
    _authController.add(_currentFirebaseUser);
  }

  void notifyProposals() => _proposalsController.add(null);
  void notifyRequests() => _requestsController.add(null);
  void notifyConversations() => _conversationsController.add(null);
  void notifyMessages() => _messagesController.add(null);
  void notifyNotifications() => _notificationsController.add(null);
  void notifyProfiles() => _profilesController.add(null);

  void _seedInitialData() {
    final now = DateTime.now();

    final ent1 = User(
      uid: 'demo-ent-1',
      fullName: 'Alice Founder',
      email: 'entrepreneur@demo.com',
      role: 'entrepreneur',
      accountStatus: 'active',
      profileComplete: true,
      createdAt: now.subtract(const Duration(days: 30)),
    );
    final ent2 = User(
      uid: 'demo-ent-2',
      fullName: 'Marcus Vance',
      email: 'marcus@demo.com',
      role: 'entrepreneur',
      accountStatus: 'active',
      profileComplete: true,
      createdAt: now.subtract(const Duration(days: 20)),
    );
    final inv1 = User(
      uid: 'demo-inv-1',
      fullName: 'Bob Investor',
      email: 'investor@demo.com',
      role: 'investor',
      accountStatus: 'active',
      profileComplete: true,
      createdAt: now.subtract(const Duration(days: 25)),
    );
    final admin1 = User(
      uid: 'demo-admin-1',
      fullName: 'Platform Admin',
      email: 'admin@demo.com',
      role: 'admin',
      accountStatus: 'active',
      profileComplete: true,
      createdAt: now.subtract(const Duration(days: 60)),
    );

    for (final u in [ent1, ent2, inv1, admin1]) {
      users[u.uid] = u;
      passwords[u.email.toLowerCase()] = demoPassword;
    }

    entrepreneurProfiles['demo-ent-1'] = EntrepreneurProfile(
      userId: 'demo-ent-1',
      displayName: 'Alice Founder',
      bio: 'Clean energy hardware & AI founder building resilient microgrids.',
      professionalBackground:
          'Ex-GridOps lead engineer, M.S. Electrical Engineering, 2 patents.',
      location: 'Austin, TX',
      websiteUrl: 'https://solarflow.example.com',
      linkedInUrl: 'https://linkedin.com/in/alice-founder',
      updatedAt: now.subtract(const Duration(days: 5)),
    );
    entrepreneurProfiles['demo-ent-2'] = EntrepreneurProfile(
      userId: 'demo-ent-2',
      displayName: 'Marcus Vance',
      bio: 'Healthcare AI entrepreneur democratizing point-of-care diagnostics.',
      professionalBackground: '8 years in clinical imaging and ML systems.',
      location: 'Boston, MA',
      websiteUrl: 'https://medscan.example.com',
      updatedAt: now.subtract(const Duration(days: 7)),
    );

    investorProfiles['demo-inv-1'] = InvestorProfile(
      userId: 'demo-inv-1',
      displayName: 'Bob Investor',
      bio: 'Seed-stage climate, SaaS, and HealthTech angel investor.',
      investorType: 'angel',
      preferredIndustries: const ['CleanTech', 'Healthcare', 'Technology'],
      minInvestmentAmount: 25000,
      maxInvestmentAmount: 300000,
      currency: 'USD',
      updatedAt: now.subtract(const Duration(days: 4)),
    );

    proposals['demo-prop-1'] = Proposal(
      id: 'demo-prop-1',
      entrepreneurId: 'demo-ent-1',
      businessName: 'SolarFlow AI',
      tagline: 'Autonomous microgrid balancing for commercial campuses',
      industry: 'CleanTech',
      category: 'Energy',
      description:
          'SolarFlow AI combines edge power electronics with predictive load forecasting to cut commercial peak-demand utility bills by 32%.',
      problemStatement:
          'Commercial solar installations waste up to 28% of generated power due to uncoordinated peak tariffs and battery degradation.',
      solution:
          'Drop-in retrofit controller + cloud optimization engine with zero downtime installation.',
      targetMarket: 'Mid-market manufacturing plants, cold storage, and logistics hubs.',
      businessModel: 'Hardware upfront (\$4,500/unit) + \$299/mo SaaS fleet optimization.',
      fundingRequired: 250000,
      currency: 'USD',
      businessStage: 'mvp',
      useOfFunds: '45% pilot deployments, 35% UL certification, 20% enterprise sales.',
      status: 'published',
      supportingDocumentUrls: const [],
      createdAt: now.subtract(const Duration(days: 6)),
      updatedAt: now.subtract(const Duration(days: 2)),
    );

    proposals['demo-prop-2'] = Proposal(
      id: 'demo-prop-2',
      entrepreneurId: 'demo-ent-2',
      businessName: 'MedScan Diagnostics',
      tagline: 'Instant smartphone triage for rural clinics',
      industry: 'Healthcare',
      category: 'MedTech',
      description:
          'FDA-track offline computer vision screening tool enabling community health workers to detect early-stage retinal and dermatological conditions.',
      problemStatement:
          'Rural clinics wait 3–6 weeks for specialist diagnostic reads.',
      solution: 'On-device quantized vision models with encrypted specialist sync.',
      targetMarket: 'Regional clinic networks and NGOs across emerging markets.',
      businessModel: 'B2B per-clinic annual license (\$1,800/year).',
      fundingRequired: 180000,
      currency: 'USD',
      businessStage: 'early_revenue',
      useOfFunds: 'Clinical validation trials and Android tablet bundle inventory.',
      status: 'published',
      supportingDocumentUrls: const [],
      createdAt: now.subtract(const Duration(days: 4)),
      updatedAt: now.subtract(const Duration(days: 1)),
    );

    proposals['demo-prop-3'] = Proposal(
      id: 'demo-prop-3',
      entrepreneurId: 'demo-ent-1',
      businessName: 'GridPulse Treasury',
      tagline: 'Automated REC & carbon credit settlement for SMEs',
      industry: 'Finance',
      category: 'FinTech',
      description:
          'Automated registry verification and instant payout rails for small solar asset owners.',
      problemStatement: 'Carbon credit verification costs exclude sub-1MW sites.',
      solution: 'Telemetry-verified automated micro-batching on registry APIs.',
      targetMarket: 'Commercial rooftop solar developers.',
      businessModel: '2.5% transaction fee on credit settlement.',
      fundingRequired: 120000,
      currency: 'USD',
      businessStage: 'prototype',
      useOfFunds: 'Registry integrations and compliance audit.',
      status: 'draft',
      supportingDocumentUrls: const [],
      createdAt: now.subtract(const Duration(days: 2)),
      updatedAt: now.subtract(const Duration(days: 2)),
    );

    interestRequests['demo-req-1'] = InterestRequest(
      id: 'demo-req-1',
      investorId: 'demo-inv-1',
      entrepreneurId: 'demo-ent-1',
      proposalId: 'demo-prop-1',
      message:
          'Impressive pilot numbers on SolarFlow AI! Would love to discuss your Q3 hardware margin.',
      status: 'accepted',
      submittedAt: now.subtract(const Duration(days: 3)),
      respondedAt: now.subtract(const Duration(days: 2)),
    );

    interestRequests['demo-req-2'] = InterestRequest(
      id: 'demo-req-2',
      investorId: 'demo-inv-1',
      entrepreneurId: 'demo-ent-2',
      proposalId: 'demo-prop-2',
      message: 'Strong traction in rural diagnostics—happy to share intro to HealthTech co-investors.',
      status: 'pending',
      submittedAt: now.subtract(const Duration(hours: 18)),
    );

    conversations['demo-conv-1'] = Conversation(
      id: 'demo-conv-1',
      participantIds: const ['demo-ent-1', 'demo-inv-1'],
      proposalId: 'demo-prop-1',
      lastMessageText: 'Happy to share our unit economics deck before Friday!',
      lastMessageTimestamp: now.subtract(const Duration(hours: 3)),
      unreadCounts: const {'demo-ent-1': 0, 'demo-inv-1': 1},
      createdAt: now.subtract(const Duration(days: 2)),
    );

    messagesByConversation['demo-conv-1'] = [
      Message(
        id: 'demo-msg-1',
        conversationId: 'demo-conv-1',
        senderId: 'demo-inv-1',
        text: 'Hi Alice, thanks for accepting the request!',
        timestamp: now.subtract(const Duration(days: 2, hours: 1)),
        readStatus: const {'demo-inv-1': true, 'demo-ent-1': true},
      ),
      Message(
        id: 'demo-msg-2',
        conversationId: 'demo-conv-1',
        senderId: 'demo-ent-1',
        text: 'Happy to share our unit economics deck before Friday!',
        timestamp: now.subtract(const Duration(hours: 3)),
        readStatus: const {'demo-ent-1': true, 'demo-inv-1': false},
      ),
    ];

    notifications['demo-notif-1'] = AppNotification(
      id: 'demo-notif-1',
      userId: 'demo-inv-1',
      title: 'Interest Request Accepted',
      body: 'Alice Founder accepted your interest in SolarFlow AI.',
      type: 'request_accepted',
      relatedId: 'demo-prop-1',
      isRead: false,
      createdAt: now.subtract(const Duration(days: 2)),
    );
    notifications['demo-notif-2'] = AppNotification(
      id: 'demo-notif-2',
      userId: 'demo-inv-1',
      title: 'New Message from Alice Founder',
      body: 'Happy to share our unit economics deck before Friday!',
      type: 'new_message',
      relatedId: 'demo-conv-1',
      isRead: false,
      createdAt: now.subtract(const Duration(hours: 3)),
    );
    notifications['demo-notif-3'] = AppNotification(
      id: 'demo-notif-3',
      userId: 'demo-ent-2',
      title: 'New Interest Request',
      body: 'Bob Investor expressed interest in MedScan Diagnostics.',
      type: 'interest_request',
      relatedId: 'demo-prop-2',
      isRead: false,
      createdAt: now.subtract(const Duration(hours: 18)),
    );

    reports['demo-rep-1'] = Report(
      id: 'demo-rep-1',
      reporterId: 'demo-inv-1',
      reportedProposalId: 'demo-prop-2',
      reason: 'misleading',
      description: 'Sample unresolved report for testing Admin moderation tools.',
      status: 'unresolved',
      submittedAt: now.subtract(const Duration(hours: 12)),
    );
  }
}

class _DemoFirebaseUser implements firebase_auth.User {
  final User _user;
  _DemoFirebaseUser(this._user);

  @override
  String get uid => _user.uid;

  @override
  String? get email => _user.email;

  @override
  String? get displayName => _user.fullName;

  @override
  Future<void> delete() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _DemoUserCredential implements firebase_auth.UserCredential {
  @override
  final firebase_auth.User? user;
  _DemoUserCredential(this.user);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _DemoAuthService implements AuthService {
  final DemoStore _store;
  _DemoAuthService(this._store);

  @override
  Stream<firebase_auth.User?> get authStateChanges => _store.authStream;

  @override
  firebase_auth.User? getCurrentUser() => _store.currentFirebaseUser;

  @override
  Future<firebase_auth.UserCredential> registerWithEmailAndPassword(
    String email,
    String password,
    String fullName,
    String role,
  ) async {
    final normalized = email.trim().toLowerCase();
    if (_store.passwords.containsKey(normalized)) {
      throw AuthException(errorEmailExists, 'email-already-in-use');
    }
    final uid = _store.nextId('user');
    final newUser = User(
      uid: uid,
      fullName: fullName.trim(),
      email: normalized,
      role: role,
      accountStatus: 'active',
      profileComplete: false,
      createdAt: DateTime.now(),
    );
    _store.users[uid] = newUser;
    _store.passwords[normalized] = password;
    _store.setCurrentUser(newUser);
    return _DemoUserCredential(_store.currentFirebaseUser);
  }

  @override
  Future<firebase_auth.UserCredential> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    final normalized = email.trim().toLowerCase();
    final expectedPassword = _store.passwords[normalized];
    if (expectedPassword == null || expectedPassword != password) {
      throw AuthException(errorInvalidCredentials, 'invalid-credential');
    }
    final user = _store.users.values.firstWhere(
      (u) => u.email.toLowerCase() == normalized,
    );
    _store.setCurrentUser(user);
    return _DemoUserCredential(_store.currentFirebaseUser);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }

  @override
  Future<void> signOut() async {
    _store.setCurrentUser(null);
  }
}

class _DemoAuthRepository implements AuthRepository {
  final DemoStore _store;
  _DemoAuthRepository(this._store);

  @override
  Future<void> createUserDocument({
    required String uid,
    required String fullName,
    required String email,
    required String role,
  }) async {
    final existing = _store.users[uid];
    _store.users[uid] = User(
      uid: uid,
      fullName: fullName,
      email: email,
      role: role,
      accountStatus: existing?.accountStatus ?? 'active',
      profileComplete: existing?.profileComplete ?? false,
      createdAt: existing?.createdAt ?? DateTime.now(),
      fcmToken: existing?.fcmToken,
    );
  }

  @override
  Future<User?> getUserDocument(String uid) async => _store.users[uid];

  @override
  Future<void> updateUserDocument({
    required String uid,
    Map<String, dynamic>? updates,
  }) async {
    final user = _store.users[uid];
    if (user == null || updates == null) return;
    _store.users[uid] = user.copyWith(
      fullName: updates['fullName'] as String?,
      accountStatus: updates['accountStatus'] as String?,
      profileComplete: updates['profileComplete'] as bool?,
      fcmToken: updates['fcmToken'] as String?,
    );
  }

  @override
  Future<void> deleteAuthAccount(String uid) async {
    final removed = _store.users.remove(uid);
    if (removed != null) {
      _store.passwords.remove(removed.email.toLowerCase());
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _DemoEntrepreneurRepository implements EntrepreneurRepository {
  final DemoStore _store;
  _DemoEntrepreneurRepository(this._store);

  @override
  Future<void> createProfile(
      String userId, EntrepreneurProfile profile) async {
    _store.entrepreneurProfiles[userId] = profile;
    _store.notifyProfiles();
  }

  @override
  Future<void> updateProfile(
      String userId, EntrepreneurProfile profile) async {
    _store.entrepreneurProfiles[userId] = profile;
    _store.notifyProfiles();
  }

  @override
  Future<EntrepreneurProfile> getProfile(String userId) async {
    final profile = _store.entrepreneurProfiles[userId];
    if (profile == null) {
      throw Exception('Entrepreneur profile not found');
    }
    return profile;
  }

  @override
  Stream<EntrepreneurProfile> watchProfile(String userId) async* {
    if (_store.entrepreneurProfiles[userId] != null) {
      yield _store.entrepreneurProfiles[userId]!;
    }
    await for (final _ in _store._profilesController.stream) {
      final p = _store.entrepreneurProfiles[userId];
      if (p != null) yield p;
    }
  }

  @override
  Future<String> uploadProfilePhoto(String userId, File imageFile) async => '';

  @override
  Future<void> acceptInterestRequest(String requestId) async {
    final req = _store.interestRequests[requestId];
    if (req == null) throw Exception('Interest request not found');
    _store.interestRequests[requestId] = req.copyWith(
      status: 'accepted',
      respondedAt: DateTime.now(),
    );

    final hasConv = _store.conversations.values.any(
      (c) =>
          c.proposalId == req.proposalId &&
          c.participantIds.contains(req.entrepreneurId) &&
          c.participantIds.contains(req.investorId),
    );
    if (!hasConv) {
      final convId = _store.nextId('conv');
      _store.conversations[convId] = Conversation(
        id: convId,
        participantIds: [req.entrepreneurId, req.investorId],
        proposalId: req.proposalId,
        lastMessageText: '',
        lastMessageTimestamp: DateTime.now(),
        unreadCounts: {req.entrepreneurId: 0, req.investorId: 0},
        createdAt: DateTime.now(),
      );
      _store.messagesByConversation[convId] = [];
      _store.notifyConversations();
    }

    final notifId = _store.nextId('notif');
    _store.notifications[notifId] = AppNotification(
      id: notifId,
      userId: req.investorId,
      title: 'Interest Request Accepted',
      body: 'Your interest request was accepted. You can now message the founder!',
      type: 'request_accepted',
      relatedId: req.proposalId,
      isRead: false,
      createdAt: DateTime.now(),
    );
    _store.notifyRequests();
    _store.notifyNotifications();
  }

  @override
  Future<void> rejectInterestRequest(String requestId) async {
    final req = _store.interestRequests[requestId];
    if (req == null) throw Exception('Interest request not found');
    _store.interestRequests[requestId] = req.copyWith(
      status: 'rejected',
      respondedAt: DateTime.now(),
    );
    final notifId = _store.nextId('notif');
    _store.notifications[notifId] = AppNotification(
      id: notifId,
      userId: req.investorId,
      title: 'Interest Request Declined',
      body: 'Your interest request was declined by the entrepreneur.',
      type: 'request_rejected',
      relatedId: req.proposalId,
      isRead: false,
      createdAt: DateTime.now(),
    );
    _store.notifyRequests();
    _store.notifyNotifications();
  }

  @override
  Stream<List<InterestRequest>> watchInterestRequests(
      String entrepreneurId) async* {
    List<InterestRequest> current() => _store.interestRequests.values
        .where((r) => r.entrepreneurId == entrepreneurId)
        .toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

    yield current();
    await for (final _ in _store._requestsController.stream) {
      yield current();
    }
  }
}

class _DemoInvestorRepository implements InvestorRepository {
  final DemoStore _store;
  _DemoInvestorRepository(this._store);

  @override
  Future<void> createProfile(String userId, InvestorProfile profile) async {
    _store.investorProfiles[userId] = profile;
    _store.notifyProfiles();
  }

  @override
  Future<void> updateProfile(String userId, InvestorProfile profile) async {
    _store.investorProfiles[userId] = profile;
    _store.notifyProfiles();
  }

  @override
  Future<InvestorProfile?> getProfile(String userId) async =>
      _store.investorProfiles[userId];

  @override
  Stream<InvestorProfile?> watchProfile(String userId) async* {
    yield _store.investorProfiles[userId];
    await for (final _ in _store._profilesController.stream) {
      yield _store.investorProfiles[userId];
    }
  }

  @override
  Future<String> uploadProfilePhoto(String userId, File imageFile) async => '';

  @override
  Future<void> deleteProfilePhoto(String photoUrl) async {}

  @override
  Future<String> sendInterestRequest(InterestRequest request) async {
    final id = _store.nextId('req');
    _store.interestRequests[id] = request.copyWith(id: id);
    final notifId = _store.nextId('notif');
    _store.notifications[notifId] = AppNotification(
      id: notifId,
      userId: request.entrepreneurId,
      title: 'New Interest Request',
      body: 'An investor expressed interest in your proposal.',
      type: 'interest_request',
      relatedId: request.proposalId,
      isRead: false,
      createdAt: DateTime.now(),
    );
    _store.notifyRequests();
    _store.notifyNotifications();
    return id;
  }

  @override
  Future<void> withdrawInterestRequest(String requestId) async {
    final req = _store.interestRequests[requestId];
    if (req == null) return;
    _store.interestRequests[requestId] = req.copyWith(status: 'withdrawn');
    _store.notifyRequests();
  }

  @override
  Stream<List<InterestRequest>> watchSentRequests(String investorId) async* {
    List<InterestRequest> current() => _store.interestRequests.values
        .where((r) => r.investorId == investorId)
        .toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

    yield current();
    await for (final _ in _store._requestsController.stream) {
      yield current();
    }
  }

  @override
  Future<InterestRequest?> getExistingRequest(
    String investorId,
    String proposalId,
  ) async {
    for (final r in _store.interestRequests.values) {
      if (r.investorId == investorId &&
          r.proposalId == proposalId &&
          (r.status == 'pending' || r.status == 'accepted' || r.status == 'rejected')) {
        return r;
      }
    }
    return null;
  }
}

class _DemoProposalRepository implements ProposalRepository {
  final DemoStore _store;
  _DemoProposalRepository(this._store);

  @override
  Future<String> createProposal(Proposal proposal) async {
    final id = _store.nextId('prop');
    _store.proposals[id] = proposal.copyWith(id: id);
    _store.notifyProposals();
    return id;
  }

  @override
  Future<void> updateProposal(String proposalId, Proposal proposal) async {
    _store.proposals[proposalId] = proposal.copyWith(
      id: proposalId,
      updatedAt: DateTime.now(),
    );
    _store.notifyProposals();
  }

  @override
  Future<void> deleteProposal(String proposalId) async {
    _store.proposals.remove(proposalId);
    _store.notifyProposals();
  }

  @override
  Future<Proposal> getProposal(String proposalId) async {
    final p = _store.proposals[proposalId];
    if (p == null) throw Exception('Proposal not found');
    return p;
  }

  @override
  Stream<List<Proposal>> watchUserProposals(String userId) async* {
    List<Proposal> current() => _store.proposals.values
        .where((p) => p.entrepreneurId == userId && p.status != 'removed')
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    yield current();
    await for (final _ in _store._proposalsController.stream) {
      yield current();
    }
  }

  @override
  Future<List<Proposal>> getPublishedProposals({
    int limit = 20,
    String? startAfter,
  }) async {
    final published = _store.proposals.values
        .where((p) => p.status == 'published')
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    var startIndex = 0;
    if (startAfter != null) {
      final idx = published.indexWhere((p) => p.id == startAfter);
      if (idx >= 0) startIndex = idx + 1;
    }
    return published.skip(startIndex).take(limit).toList();
  }

  @override
  Future<List<Proposal>> searchProposals(
    String searchQuery, {
    ProposalFilters? filters,
    int limit = 100,
  }) async {
    final q = searchQuery.trim().toLowerCase();
    final filtered = _store.proposals.values.where((p) {
      if (p.status != 'published') return false;
      if (q.isNotEmpty &&
          !p.businessName.toLowerCase().contains(q) &&
          !p.tagline.toLowerCase().contains(q)) {
        return false;
      }
      if (filters != null) {
        if (filters.industry != null && p.industry != filters.industry) {
          return false;
        }
        if (filters.category != null && p.category != filters.category) {
          return false;
        }
        if (filters.businessStage != null &&
            p.businessStage != filters.businessStage) {
          return false;
        }
        if (filters.minFunding != null &&
            p.fundingRequired < filters.minFunding!) {
          return false;
        }
        if (filters.maxFunding != null &&
            p.fundingRequired > filters.maxFunding!) {
          return false;
        }
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered.take(limit).toList();
  }

  @override
  Future<String> uploadProposalImage(String proposalId, File imageFile) async =>
      '';

  @override
  Future<String> uploadSupportingDocument(
          String proposalId, File documentFile) async =>
      '';

  @override
  Future<String> uploadBusinessLogo(String proposalId, File logoFile) async =>
      '';
}

class _DemoMessagingRepository implements MessagingRepository {
  final DemoStore _store;
  _DemoMessagingRepository(this._store);

  @override
  Future<String> createConversation(
      String userId1, String userId2, String proposalId) async {
    final id = _store.nextId('conv');
    _store.conversations[id] = Conversation(
      id: id,
      participantIds: [userId1, userId2],
      proposalId: proposalId,
      lastMessageText: '',
      lastMessageTimestamp: DateTime.now(),
      unreadCounts: {userId1: 0, userId2: 0},
      createdAt: DateTime.now(),
    );
    _store.messagesByConversation[id] = [];
    _store.notifyConversations();
    return id;
  }

  @override
  Future<Conversation?> getExistingConversation(
      String userId1, String userId2, String proposalId) async {
    for (final c in _store.conversations.values) {
      if (c.proposalId == proposalId &&
          c.participantIds.contains(userId1) &&
          c.participantIds.contains(userId2)) {
        return c;
      }
    }
    return null;
  }

  @override
  Future<Conversation?> getConversationById(String conversationId) async =>
      _store.conversations[conversationId];

  @override
  Stream<List<Conversation>> watchConversations(String userId) async* {
    List<Conversation> current() => _store.conversations.values
        .where((c) => c.participantIds.contains(userId))
        .toList()
      ..sort(
          (a, b) => b.lastMessageTimestamp.compareTo(a.lastMessageTimestamp));

    yield current();
    await for (final _ in _store._conversationsController.stream) {
      yield current();
    }
  }

  @override
  Future<void> sendMessage(String conversationId, Message message) async {
    final conv = _store.conversations[conversationId];
    if (conv == null) throw Exception('Conversation not found');
    final id = _store.nextId('msg');
    final list = _store.messagesByConversation.putIfAbsent(
      conversationId,
      () => [],
    );
    list.add(message.copyWith(id: id));

    final recipientId = conv.participantIds.firstWhere(
      (p) => p != message.senderId,
      orElse: () => message.senderId,
    );
    final updatedUnread = Map<String, int>.from(conv.unreadCounts);
    updatedUnread[recipientId] = (updatedUnread[recipientId] ?? 0) + 1;

    _store.conversations[conversationId] = conv.copyWith(
      lastMessageText: message.text,
      lastMessageTimestamp: message.timestamp,
      unreadCounts: updatedUnread,
    );

    final senderName = _store.users[message.senderId]?.fullName ?? 'New message';
    final notifId = _store.nextId('notif');
    _store.notifications[notifId] = AppNotification(
      id: notifId,
      userId: recipientId,
      title: 'New Message from $senderName',
      body: message.text,
      type: 'new_message',
      relatedId: conversationId,
      isRead: false,
      createdAt: message.timestamp,
    );

    _store.notifyMessages();
    _store.notifyConversations();
    _store.notifyNotifications();
  }

  @override
  Stream<List<Message>> watchMessages(String conversationId) async* {
    List<Message> current() =>
        List<Message>.from(_store.messagesByConversation[conversationId] ?? [])
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    yield current();
    await for (final _ in _store._messagesController.stream) {
      yield current();
    }
  }

  @override
  Future<void> markMessagesAsRead(String conversationId, String userId) async {
    final conv = _store.conversations[conversationId];
    if (conv != null) {
      final updatedUnread = Map<String, int>.from(conv.unreadCounts);
      updatedUnread[userId] = 0;
      _store.conversations[conversationId] =
          conv.copyWith(unreadCounts: updatedUnread);
    }
    final list = _store.messagesByConversation[conversationId];
    if (list != null) {
      for (var i = 0; i < list.length; i++) {
        final m = list[i];
        if (m.senderId != userId) {
          final updatedRead = Map<String, bool>.from(m.readStatus);
          updatedRead[userId] = true;
          list[i] = m.copyWith(readStatus: updatedRead);
        }
      }
    }
    _store.notifyMessages();
    _store.notifyConversations();
  }

  @override
  Future<int> getUnreadMessageCount(
      String conversationId, String userId) async {
    return _store.conversations[conversationId]?.unreadCounts[userId] ?? 0;
  }
}

class _DemoNotificationRepository implements NotificationRepository {
  final DemoStore _store;
  _DemoNotificationRepository(this._store);

  @override
  Future<void> createNotification(AppNotification notification) async {
    final id = _store.nextId('notif');
    _store.notifications[id] = notification.copyWith(id: id);
    _store.notifyNotifications();
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) async* {
    List<AppNotification> current() => _store.notifications.values
        .where((n) => n.userId == userId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    yield current();
    await for (final _ in _store._notificationsController.stream) {
      yield current();
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final existing = _store.notifications[notificationId];
    if (existing != null) {
      _store.notifications[notificationId] = existing.copyWith(isRead: true);
      _store.notifyNotifications();
    }
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    for (final entry in _store.notifications.entries.toList()) {
      if (entry.value.userId == userId && !entry.value.isRead) {
        _store.notifications[entry.key] = entry.value.copyWith(isRead: true);
      }
    }
    _store.notifyNotifications();
  }

  @override
  Future<int> getUnreadCount(String userId) async => _store.notifications.values
      .where((n) => n.userId == userId && !n.isRead)
      .length;

  @override
  Future<void> sendPushNotification(
    String userId,
    String title,
    String body,
    Map<String, dynamic> data,
  ) async {
    debugPrint('Demo FCM notification for $userId: $title - $body');
  }

  @override
  Future<void> saveFcmToken(String userId, String token) async {}

  @override
  Future<String?> getFcmToken() async => 'demo-fcm-token';

  @override
  Future<bool> requestNotificationPermission() async => true;
}

class _DemoFcmService implements FcmService {
  @override
  Future<void> initializeForUser(
    String userId, {
    void Function(String title, String body, Map<String, dynamic> data)?
        onForegroundMessage,
    void Function(Map<String, dynamic> data)? onNotificationTap,
  }) async {}

  @override
  Future<void> dispose() async {}
}

class _DemoAdminRepository implements AdminRepository {
  final DemoStore _store;
  _DemoAdminRepository(this._store);

  @override
  Future<List<User>> getAllUsers({String? searchQuery}) async {
    final list = _store.users.values.toList();
    if (searchQuery == null || searchQuery.trim().isEmpty) return list;
    final q = searchQuery.trim().toLowerCase();
    return list
        .where((u) =>
            u.fullName.toLowerCase().contains(q) ||
            u.email.toLowerCase().contains(q))
        .toList();
  }

  @override
  Future<void> blockUser(String userId) async {
    final user = _store.users[userId];
    if (user != null) {
      _store.users[userId] = user.copyWith(accountStatus: 'blocked');
    }
  }

  @override
  Future<void> unblockUser(String userId) async {
    final user = _store.users[userId];
    if (user != null) {
      _store.users[userId] = user.copyWith(accountStatus: 'active');
    }
  }

  @override
  Future<List<Proposal>> getAllProposals({String? searchQuery}) async {
    final list = _store.proposals.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (searchQuery == null || searchQuery.trim().isEmpty) return list;
    final q = searchQuery.trim().toLowerCase();
    return list
        .where((p) =>
            p.businessName.toLowerCase().contains(q) ||
            (_store.users[p.entrepreneurId]?.fullName
                    .toLowerCase()
                    .contains(q) ??
                false))
        .toList();
  }

  @override
  Future<void> removeProposal(String proposalId) async {
    final p = _store.proposals[proposalId];
    if (p != null) {
      _store.proposals[proposalId] = p.copyWith(status: 'removed');
      _store.notifyProposals();
    }
  }

  @override
  Future<List<Report>> getAllReports() async {
    return _store.reports.values.toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
  }

  @override
  Future<void> resolveReport(String reportId) async {
    final r = _store.reports[reportId];
    if (r != null) {
      _store.reports[reportId] = r.copyWith(
        status: 'resolved',
        resolvedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<void> dismissReport(String reportId) async {
    final r = _store.reports[reportId];
    if (r != null) {
      _store.reports[reportId] = r.copyWith(
        status: 'dismissed',
        resolvedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<void> submitReport(Report report) async {
    final id = _store.nextId('rep');
    _store.reports[id] = report.copyWith(
      id: id,
      status: 'unresolved',
      submittedAt: DateTime.now(),
    );
  }

  @override
  Future<Map<String, int>> getPlatformStatistics() async {
    return {
      'users': _store.users.length,
      'proposals':
          _store.proposals.values.where((p) => p.status == 'published').length,
      'unresolvedReports':
          _store.reports.values.where((r) => r.status == 'unresolved').length,
    };
  }
}

/// Creates Riverpod [Override]s enabling the complete UI and flows to run locally without Firebase.
List<Override> createDemoOverrides([DemoStore? providedStore]) {
  final store = providedStore ?? DemoStore();
  return [
    isDemoModeProvider.overrideWithValue(true),
    authServiceProvider.overrideWithValue(_DemoAuthService(store)),
    authRepositoryProvider.overrideWithValue(_DemoAuthRepository(store)),
    authStateProvider.overrideWith((ref) async* {
      yield store.currentFirebaseUser;
      yield* store.authStream;
    }),
    entrepreneurRepositoryProvider
        .overrideWithValue(_DemoEntrepreneurRepository(store)),
    investorRepositoryProvider.overrideWithValue(_DemoInvestorRepository(store)),
    proposalRepositoryProvider.overrideWithValue(_DemoProposalRepository(store)),
    messagingRepositoryProvider
        .overrideWithValue(_DemoMessagingRepository(store)),
    notificationRepositoryProvider
        .overrideWithValue(_DemoNotificationRepository(store)),
    fcmServiceProvider.overrideWithValue(_DemoFcmService()),
    adminRepositoryProvider.overrideWithValue(_DemoAdminRepository(store)),
    participantPhotoUrlProvider.overrideWith((ref, userId) async {
      return store.entrepreneurProfiles[userId]?.profilePhotoUrl ??
          store.investorProfiles[userId]?.profilePhotoUrl;
    }),
    onboardingCompleteProvider.overrideWith((ref) async => false),
    entrepreneurDashboardProvider.overrideWith((ref) async {
      final userId = ref.watch(currentUserIdProvider) ??
          (await ref.watch(authStateProvider.future))?.uid;
      if (userId == null) {
        return const EntrepreneurDashboardSummary(
          draftCount: 0,
          publishedCount: 0,
          closedCount: 0,
          pendingRequestCount: 0,
          recentActivities: [],
        );
      }

      var draftCount = 0;
      var publishedCount = 0;
      var closedCount = 0;
      final proposalNames = <String, String>{};
      for (final p in store.proposals.values.where(
        (p) => p.entrepreneurId == userId,
      )) {
        if (p.id != null) proposalNames[p.id!] = p.businessName;
        if (p.status == 'draft') draftCount++;
        if (p.status == 'published') publishedCount++;
        if (p.status == 'closed') closedCount++;
      }

      var pendingRequestCount = 0;
      final activities = <EntrepreneurActivityItem>[];
      for (final req in store.interestRequests.values.where(
        (r) => r.entrepreneurId == userId,
      )) {
        if (req.status == 'pending') pendingRequestCount++;
        final title = proposalNames[req.proposalId] ?? 'your proposal';
        activities.add(
          EntrepreneurActivityItem(
            id: 'req_${req.id}',
            title: req.status == 'pending'
                ? 'New interest request'
                : 'Interest request ${req.status}',
            subtitle: 'For $title',
            timestamp: req.submittedAt,
            type: 'interest_request',
          ),
        );
      }
      for (final conv in store.conversations.values.where(
        (c) => c.participantIds.contains(userId),
      )) {
        final title = proposalNames[conv.proposalId] ?? 'a proposal';
        activities.add(
          EntrepreneurActivityItem(
            id: 'conv_${conv.id}',
            title: 'Conversation started',
            subtitle: 'Discussing $title',
            timestamp: conv.createdAt,
            type: 'conversation',
          ),
        );
      }
      activities.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return EntrepreneurDashboardSummary(
        draftCount: draftCount,
        publishedCount: publishedCount,
        closedCount: closedCount,
        pendingRequestCount: pendingRequestCount,
        recentActivities: activities.take(maxRecentActivityEvents).toList(),
      );
    }),
    investorDashboardProvider.overrideWith((ref) async {
      final userId = ref.watch(currentUserIdProvider) ??
          (await ref.watch(authStateProvider.future))?.uid;
      final recommended = await ref
          .watch(proposalRepositoryProvider)
          .getPublishedProposals(limit: maxRecommendedProposals);

      if (userId == null) {
        return InvestorDashboardSummary(
          recommendedProposals: recommended,
          pendingCount: 0,
          acceptedCount: 0,
          rejectedCount: 0,
          activeConversations: const [],
        );
      }

      var pending = 0;
      var accepted = 0;
      var rejected = 0;
      for (final req in store.interestRequests.values.where(
        (r) => r.investorId == userId,
      )) {
        if (req.status == 'pending') pending++;
        if (req.status == 'accepted') accepted++;
        if (req.status == 'rejected') rejected++;
      }

      final conversations = store.conversations.values
          .where((c) => c.participantIds.contains(userId))
          .toList()
        ..sort(
            (a, b) => b.lastMessageTimestamp.compareTo(a.lastMessageTimestamp));

      return InvestorDashboardSummary(
        recommendedProposals: recommended,
        pendingCount: pending,
        acceptedCount: accepted,
        rejectedCount: rejected,
        activeConversations: conversations,
      );
    }),
  ];
}
