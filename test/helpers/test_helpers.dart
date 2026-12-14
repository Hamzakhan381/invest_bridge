import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:invest_bridge/features/admin/domain/report_model.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:invest_bridge/features/entrepreneur/domain/entrepreneur_profile_model.dart';
import 'package:invest_bridge/features/investor/domain/investor_profile_model.dart';
import 'package:invest_bridge/features/messaging/domain/conversation_model.dart';
import 'package:invest_bridge/features/messaging/domain/message_model.dart';
import 'package:invest_bridge/features/notifications/domain/notification_model.dart';
import 'package:invest_bridge/features/proposals/domain/interest_request_model.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';

/// Shared factories and widget wrappers for unit, widget, and integration tests.
class TestHelpers {
  static User createTestUser({
    String uid = 'user-1',
    String fullName = 'Test User',
    String email = 'test@example.com',
    String role = 'entrepreneur',
    String accountStatus = 'active',
    bool profileComplete = true,
    DateTime? createdAt,
    String? fcmToken,
  }) {
    return User(
      uid: uid,
      fullName: fullName,
      email: email,
      role: role,
      accountStatus: accountStatus,
      profileComplete: profileComplete,
      createdAt: createdAt ?? DateTime(2024, 1, 1),
      fcmToken: fcmToken,
    );
  }

  static EntrepreneurProfile createTestEntrepreneurProfile({
    String userId = 'ent-1',
    String displayName = 'Alice Founder',
    String? profilePhotoUrl,
    String bio = 'Serial founder in clean energy.',
    String professionalBackground = '10 years in solar hardware.',
    String location = 'Austin, TX',
    String? websiteUrl = 'https://example.com',
    String? linkedInUrl = 'https://linkedin.com/in/alice',
    DateTime? updatedAt,
  }) {
    return EntrepreneurProfile(
      userId: userId,
      displayName: displayName,
      profilePhotoUrl: profilePhotoUrl,
      bio: bio,
      professionalBackground: professionalBackground,
      location: location,
      websiteUrl: websiteUrl,
      linkedInUrl: linkedInUrl,
      updatedAt: updatedAt ?? DateTime(2024, 2, 1),
    );
  }

  static InvestorProfile createTestInvestorProfile({
    String userId = 'inv-1',
    String displayName = 'Bob Angel',
    String? profilePhotoUrl,
    String bio = 'Seed-stage climate investor.',
    String investorType = 'angel',
    List<String> preferredIndustries = const ['CleanTech', 'Technology'],
    double minInvestmentAmount = 25000,
    double maxInvestmentAmount = 250000,
    String currency = 'USD',
    DateTime? updatedAt,
  }) {
    return InvestorProfile(
      userId: userId,
      displayName: displayName,
      profilePhotoUrl: profilePhotoUrl,
      bio: bio,
      investorType: investorType,
      preferredIndustries: preferredIndustries,
      minInvestmentAmount: minInvestmentAmount,
      maxInvestmentAmount: maxInvestmentAmount,
      currency: currency,
      updatedAt: updatedAt ?? DateTime(2024, 2, 1),
    );
  }

  static Proposal createTestProposal({
    String? id = 'prop-1',
    String entrepreneurId = 'ent-1',
    String businessName = 'SolarFlow',
    String tagline = 'Smart microgrid controllers',
    String industry = 'CleanTech',
    String category = 'Energy',
    String description = 'Detailed description of SolarFlow.',
    String problemStatement = 'Grid instability slows renewable adoption.',
    String solution = 'AI edge load balancing hardware.',
    String targetMarket = 'Commercial real estate.',
    String businessModel = 'Hardware + SaaS recurring monitoring.',
    double fundingRequired = 150000,
    String currency = 'USD',
    String businessStage = 'mvp',
    String useOfFunds = 'Pilot deployments and UL certification.',
    String status = 'published',
    List<String> supportingDocumentUrls = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Proposal(
      id: id,
      entrepreneurId: entrepreneurId,
      businessName: businessName,
      tagline: tagline,
      industry: industry,
      category: category,
      description: description,
      problemStatement: problemStatement,
      solution: solution,
      targetMarket: targetMarket,
      businessModel: businessModel,
      fundingRequired: fundingRequired,
      currency: currency,
      businessStage: businessStage,
      useOfFunds: useOfFunds,
      status: status,
      supportingDocumentUrls: supportingDocumentUrls,
      createdAt: createdAt ?? DateTime(2024, 3, 1),
      updatedAt: updatedAt ?? DateTime(2024, 3, 1),
    );
  }

  static InterestRequest createTestInterestRequest({
    String? id = 'req-1',
    String investorId = 'inv-1',
    String entrepreneurId = 'ent-1',
    String proposalId = 'prop-1',
    String message = 'Interested in joining your seed round.',
    String status = 'pending',
    DateTime? submittedAt,
    DateTime? respondedAt,
  }) {
    return InterestRequest(
      id: id,
      investorId: investorId,
      entrepreneurId: entrepreneurId,
      proposalId: proposalId,
      message: message,
      status: status,
      submittedAt: submittedAt ?? DateTime(2024, 4, 1),
      respondedAt: respondedAt,
    );
  }

  static Conversation createTestConversation({
    String? id = 'conv-1',
    List<String> participantIds = const ['ent-1', 'inv-1'],
    String proposalId = 'prop-1',
    String lastMessageText = 'Hello!',
    DateTime? lastMessageTimestamp,
    Map<String, int> unreadCounts = const {'ent-1': 0, 'inv-1': 1},
    DateTime? createdAt,
  }) {
    return Conversation(
      id: id,
      participantIds: participantIds,
      proposalId: proposalId,
      lastMessageText: lastMessageText,
      lastMessageTimestamp: lastMessageTimestamp ?? DateTime(2024, 5, 1),
      unreadCounts: unreadCounts,
      createdAt: createdAt ?? DateTime(2024, 5, 1),
    );
  }

  static Message createTestMessage({
    String? id = 'msg-1',
    String conversationId = 'conv-1',
    String senderId = 'inv-1',
    String text = 'Looking forward to connecting!',
    DateTime? timestamp,
    Map<String, bool> readStatus = const {'inv-1': true, 'ent-1': false},
  }) {
    return Message(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      text: text,
      timestamp: timestamp ?? DateTime(2024, 5, 1, 10, 0),
      readStatus: readStatus,
    );
  }

  static AppNotification createTestNotification({
    String? id = 'notif-1',
    String userId = 'ent-1',
    String title = 'New Interest Request',
    String body = 'Bob Angel expressed interest in SolarFlow.',
    String type = 'interest_request',
    String? relatedId = 'prop-1',
    bool isRead = false,
    DateTime? createdAt,
  }) {
    return AppNotification(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      relatedId: relatedId,
      isRead: isRead,
      createdAt: createdAt ?? DateTime(2024, 5, 2),
    );
  }

  static Report createTestReport({
    String? id = 'rep-1',
    String reporterId = 'inv-1',
    String? reportedUserId,
    String? reportedProposalId = 'prop-1',
    String reason = 'spam',
    String description = 'Duplicate spam submission.',
    String status = 'unresolved',
    DateTime? submittedAt,
    DateTime? resolvedAt,
  }) {
    return Report(
      id: id,
      reporterId: reporterId,
      reportedUserId: reportedUserId,
      reportedProposalId: reportedProposalId,
      reason: reason,
      description: description,
      status: status,
      submittedAt: submittedAt ?? DateTime(2024, 5, 3),
      resolvedAt: resolvedAt,
    );
  }

  static Widget wrapWithScope({
    required Widget child,
    List<Override> overrides = const [],
  }) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: child),
    );
  }
}
