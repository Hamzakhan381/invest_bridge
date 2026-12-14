# Design Document

## Overview

The Investor-Entrepreneur Connector is a cross-platform mobile application built with Flutter that connects entrepreneurs seeking investment with potential investors. The application employs a three-tier architecture pattern with clear separation between presentation, business logic, and data layers, leveraging Firebase as the backend-as-a-service and Riverpod for state management.

### Core Architecture Principles

The design follows these architectural principles:

1. **Layered Architecture**: Separation of concerns across presentation (UI), domain (business logic), and data (repositories) layers
2. **Dependency Inversion**: High-level modules depend on abstractions rather than concrete implementations through Riverpod providers
3. **Single Responsibility**: Each component has a single, well-defined purpose
4. **Reactive State Management**: UI reacts to state changes through Riverpod's declarative pattern
5. **Stream-Based Reactivity**: Real-time data updates via Firebase streams consumed through StreamProvider

### Technology Stack

- **Frontend Framework**: Flutter 3.16+ (Material Design 3 enabled by default)
- **State Management**: Riverpod 2.x (AsyncNotifier, StreamProvider, StateProvider)
- **Navigation**: GoRouter 13+ (declarative routing with authentication guards)
- **Backend Services**:
  - Firebase Authentication (email/password auth, custom claims for roles)
  - Cloud Firestore (NoSQL document database)
  - Firebase Storage (file and image storage)
  - Firebase Cloud Messaging (push notifications)
- **UI Framework**: Material Design 3 with custom theme
- **Form Validation**: Custom validator utilities
- **Testing**: flutter_test (unit, widget, integration tests)

### Role-Based Access Control

The application serves three distinct user roles, each with dedicated navigation stacks and permissions:

- **Entrepreneur**: Creates and manages business proposals, reviews investor interest requests, engages in messaging
- **Investor**: Discovers and filters proposals, sends interest requests, communicates with entrepreneurs
- **Administrator**: Moderates users and proposals, reviews reports, manages platform content

Roles are enforced at multiple layers: Firebase custom claims for backend authorization, Firestore security rules for data access, and GoRouter redirects for navigation control.

---

## Architecture

### Layer Structure

The application follows a three-layer architecture:

```
lib/
├── main.dart
├── app/
│   ├── router.dart                 # GoRouter configuration with guards
│   ├── theme.dart                  # Material Design 3 theme
│   └── providers.dart              # Root-level Riverpod providers
├── features/
│   ├── auth/
│   │   ├── data/
│   │   │   ├── auth_repository.dart
│   │   │   └── auth_service.dart
│   │   ├── domain/
│   │   │   └── user_model.dart
│   │   ├── presentation/
│   │   │   ├── login_screen.dart
│   │   │   ├── registration_screen.dart
│   │   │   ├── forgot_password_screen.dart
│   │   │   └── splash_screen.dart
│   │   └── providers/
│   │       └── auth_providers.dart
│   ├── entrepreneur/
│   │   ├── data/
│   │   │   └── entrepreneur_repository.dart
│   │   ├── domain/
│   │   │   └── entrepreneur_profile_model.dart
│   │   ├── presentation/
│   │   │   ├── entrepreneur_dashboard.dart
│   │   │   ├── profile_form_screen.dart
│   │   │   └── interest_request_list_screen.dart
│   │   └── providers/
│   │       └── entrepreneur_providers.dart
│   ├── investor/
│   │   ├── data/
│   │   │   └── investor_repository.dart
│   │   ├── domain/
│   │   │   └── investor_profile_model.dart
│   │   ├── presentation/
│   │   │   ├── investor_dashboard.dart
│   │   │   ├── profile_form_screen.dart
│   │   │   ├── discovery_feed_screen.dart
│   │   │   ├── sent_requests_screen.dart
│   │   │   └── send_interest_dialog.dart
│   │   └── providers/
│   │       └── investor_providers.dart
│   ├── proposals/
│   │   ├── data/
│   │   │   └── proposal_repository.dart
│   │   ├── domain/
│   │   │   └── proposal_model.dart
│   │   ├── presentation/
│   │   │   ├── proposal_form_screen.dart
│   │   │   ├── proposal_detail_screen.dart
│   │   │   └── widgets/
│   │   │       └── proposal_card.dart
│   │   └── providers/
│   │       └── proposal_providers.dart
│   ├── messaging/
│   │   ├── data/
│   │   │   └── messaging_repository.dart
│   │   ├── domain/
│   │   │   ├── conversation_model.dart
│   │   │   └── message_model.dart
│   │   ├── presentation/
│   │   │   ├── conversation_list_screen.dart
│   │   │   └── chat_screen.dart
│   │   └── providers/
│   │       └── messaging_providers.dart
│   ├── notifications/
│   │   ├── data/
│   │   │   └── notification_repository.dart
│   │   ├── domain/
│   │   │   └── notification_model.dart
│   │   ├── presentation/
│   │   │   └── notification_list_screen.dart
│   │   └── providers/
│   │       └── notification_providers.dart
│   ├── admin/
│   │   ├── data/
│   │   │   └── admin_repository.dart
│   │   ├── domain/
│   │   │   └── report_model.dart
│   │   ├── presentation/
│   │   │   ├── admin_dashboard.dart
│   │   │   ├── user_management_screen.dart
│   │   │   ├── proposal_moderation_screen.dart
│   │   │   └── report_management_screen.dart
│   │   └── providers/
│   │       └── admin_providers.dart
│   └── onboarding/
│       └── presentation/
│           └── onboarding_screen.dart
├── shared/
│   ├── utils/
│   │   ├── validators.dart
│   │   └── constants.dart
│   ├── widgets/
│   │   ├── loading_indicator.dart
│   │   ├── error_display.dart
│   │   └── custom_text_field.dart
│   └── extensions/
│       └── string_extensions.dart
└── firebase_options.dart           # Generated Firebase config
```

### Data Flow

1. **User Interaction**: User interacts with UI widgets in the presentation layer
2. **State Notification**: Widget calls methods on Riverpod providers (AsyncNotifier or StateNotifier)
3. **Business Logic Execution**: Provider executes business logic and calls repository methods
4. **Data Access**: Repository methods interact with Firebase services (Firestore, Auth, Storage)
5. **State Update**: Repository returns data, provider updates state
6. **UI Rebuild**: Riverpod notifies listening widgets, triggering rebuild with new state

### State Management Strategy

**Riverpod Providers Used**:

- **StreamProvider**: For real-time Firebase streams (conversations, notifications, dashboard counts)
- **FutureProvider**: For one-time async data fetches (profile data, proposal lists)
- **AsyncNotifierProvider**: For stateful operations with async methods (form submissions, CRUD operations)
- **StateProvider**: For simple UI state (search filters, selected tabs)
- **Provider**: For read-only dependencies (repositories, validators)

**Example Provider Pattern**:

```dart
// Repository provider (dependency)
final proposalRepositoryProvider = Provider<ProposalRepository>((ref) {
  return ProposalRepository(FirebaseFirestore.instance, FirebaseStorage.instance);
});

// Stream provider for real-time proposal list
final userProposalsStreamProvider = StreamProvider.autoDispose<List<Proposal>>((ref) {
  final repository = ref.watch(proposalRepositoryProvider);
  final userId = ref.watch(currentUserIdProvider);
  return repository.watchUserProposals(userId);
});

// AsyncNotifier for stateful operations
class ProposalFormNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}
  
  Future<void> saveProposal(Proposal proposal) async {
    state = const AsyncLoading();
    final repository = ref.read(proposalRepositoryProvider);
    state = await AsyncValue.guard(() => repository.saveProposal(proposal));
  }
}
```

### Navigation Architecture

**GoRouter Configuration**:

GoRouter manages declarative routing with authentication guards and role-based redirects. The router listens to the authentication state stream and redirects users based on their login status, role, and profile completion state.

**Route Structure**:

```
/ (root)
├── /splash
├── /login
├── /register
├── /forgot-password
├── /onboarding
├── /entrepreneur
│   ├── /entrepreneur/dashboard
│   ├── /entrepreneur/profile
│   ├── /entrepreneur/proposals
│   ├── /entrepreneur/proposals/create
│   ├── /entrepreneur/proposals/:id/edit
│   ├── /entrepreneur/interest-requests
│   ├── /entrepreneur/conversations
│   ├── /entrepreneur/conversations/:id
│   └── /entrepreneur/notifications
├── /investor
│   ├── /investor/dashboard
│   ├── /investor/profile
│   ├── /investor/discover
│   ├── /investor/proposals/:id
│   ├── /investor/sent-requests
│   ├── /investor/conversations
│   ├── /investor/conversations/:id
│   └── /investor/notifications
└── /admin
    ├── /admin/dashboard
    ├── /admin/users
    ├── /admin/proposals
    └── /admin/reports
```

**Redirect Logic**:

```dart
redirect: (context, state) {
  final authState = ref.read(authStateProvider);
  final isAuthenticated = authState.user != null;
  final isBlocked = authState.user?.accountStatus == 'blocked';
  final profileComplete = authState.user?.profileComplete ?? false;
  final role = authState.user?.role;
  
  // Blocked users always redirect to login
  if (isBlocked) return '/login';
  
  // Unauthenticated users on protected routes redirect to login
  if (!isAuthenticated && !_publicRoutes.contains(state.location)) {
    return '/login';
  }
  
  // Authenticated users on login/register redirect to dashboard
  if (isAuthenticated && _authRoutes.contains(state.location)) {
    return _getDashboardForRole(role);
  }
  
  // Incomplete profile redirects to profile form
  if (isAuthenticated && !profileComplete && !state.location.contains('/profile')) {
    return '/${role}/profile';
  }
  
  // Role-based access control
  if (isAuthenticated && !_isRouteAllowedForRole(state.location, role)) {
    return _getDashboardForRole(role);
  }
  
  return null; // No redirect needed
}
```

---

## Components and Interfaces

### Authentication Service

**Purpose**: Manages Firebase Authentication operations and session state.

**Interface**:

```dart
abstract class AuthService {
  Stream<User?> get authStateChanges;
  Future<UserCredential> registerWithEmailAndPassword(String email, String password, String fullName, String role);
  Future<UserCredential> signInWithEmailAndPassword(String email, String password);
  Future<void> sendPasswordResetEmail(String email);
  Future<void> signOut();
  User? getCurrentUser();
}
```

**Implementation Notes**:

- Wraps Firebase Authentication calls with error handling
- Creates Firestore user document on registration
- Implements rollback logic if Firestore write fails after auth account creation
- Throws custom exceptions for specific error cases (email already exists, invalid credentials, blocked account)

### Repository Layer

Repositories abstract data access and provide domain-specific interfaces to the Firebase services. Each repository handles a specific domain (proposals, profiles, conversations, etc.).

#### ProposalRepository

**Responsibilities**:
- Create, read, update, delete proposal documents
- Upload and delete proposal images and supporting documents
- Query proposals with filters (industry, category, business stage, funding range)
- Stream real-time proposal updates

**Key Methods**:

```dart
abstract class ProposalRepository {
  Future<String> createProposal(Proposal proposal, String userId);
  Future<void> updateProposal(String proposalId, Proposal proposal);
  Future<void> deleteProposal(String proposalId);
  Future<Proposal> getProposal(String proposalId);
  Stream<List<Proposal>> watchUserProposals(String userId);
  Future<List<Proposal>> getPublishedProposals({int limit = 20, String? startAfter});
  Future<List<Proposal>> searchProposals(String query, {ProposalFilters? filters});
  Future<String> uploadProposalImage(String proposalId, File imageFile);
  Future<String> uploadSupportingDocument(String proposalId, File documentFile);
  Future<void> deleteProposalFiles(String proposalId);
}
```

#### EntrepreneurRepository

**Responsibilities**:
- Create and update entrepreneur profile documents
- Upload and update profile photos
- Retrieve entrepreneur profiles for display
- Manage interest request responses (accept/reject)

**Key Methods**:

```dart
abstract class EntrepreneurRepository {
  Future<void> createProfile(String userId, EntrepreneurProfile profile);
  Future<void> updateProfile(String userId, EntrepreneurProfile profile);
  Future<EntrepreneurProfile> getProfile(String userId);
  Future<String> uploadProfilePhoto(String userId, File imageFile);
  Future<void> acceptInterestRequest(String requestId);
  Future<void> rejectInterestRequest(String requestId);
  Stream<List<InterestRequest>> watchInterestRequests(String entrepreneurId);
}
```

#### InvestorRepository

**Responsibilities**:
- Create and update investor profile documents
- Upload and update profile photos
- Retrieve investor profiles for display
- Manage sent interest requests (create, withdraw)

**Key Methods**:

```dart
abstract class InvestorRepository {
  Future<void> createProfile(String userId, InvestorProfile profile);
  Future<void> updateProfile(String userId, InvestorProfile profile);
  Future<InvestorProfile> getProfile(String userId);
  Future<String> uploadProfilePhoto(String userId, File imageFile);
  Future<void> sendInterestRequest(InterestRequest request);
  Future<void> withdrawInterestRequest(String requestId);
  Stream<List<InterestRequest>> watchSentRequests(String investorId);
  Future<InterestRequest?> getExistingRequest(String investorId, String proposalId);
}
```

#### MessagingRepository

**Responsibilities**:
- Create conversation documents
- Send and retrieve messages
- Mark messages as read
- Stream real-time message and conversation updates

**Key Methods**:

```dart
abstract class MessagingRepository {
  Future<String> createConversation(String userId1, String userId2, String proposalId);
  Future<Conversation?> getExistingConversation(String userId1, String userId2, String proposalId);
  Stream<List<Conversation>> watchConversations(String userId);
  Future<void> sendMessage(String conversationId, Message message);
  Stream<List<Message>> watchMessages(String conversationId);
  Future<void> markMessagesAsRead(String conversationId, String userId);
  Future<int> getUnreadMessageCount(String conversationId, String userId);
}
```

#### NotificationRepository

**Responsibilities**:
- Create notification documents
- Retrieve and stream notifications
- Mark notifications as read
- Send FCM push notifications

**Key Methods**:

```dart
abstract class NotificationRepository {
  Future<void> createNotification(AppNotification notification);
  Stream<List<AppNotification>> watchNotifications(String userId);
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead(String userId);
  Future<int> getUnreadCount(String userId);
  Future<void> sendPushNotification(String userId, String title, String body, Map<String, dynamic> data);
  Future<void> saveFcmToken(String userId, String token);
}
```

#### AdminRepository

**Responsibilities**:
- Retrieve and filter users
- Block and unblock user accounts
- Retrieve and filter proposals for moderation
- Remove proposals
- Retrieve, resolve, and dismiss reports

**Key Methods**:

```dart
abstract class AdminRepository {
  Future<List<User>> getAllUsers({String? searchQuery});
  Future<void> blockUser(String userId);
  Future<void> unblockUser(String userId);
  Future<List<Proposal>> getAllProposals({String? searchQuery});
  Future<void> removeProposal(String proposalId);
  Future<List<Report>> getAllReports();
  Future<void> resolveReport(String reportId);
  Future<void> dismissReport(String reportId);
  Future<void> submitReport(Report report);
  Future<Map<String, int>> getPlatformStatistics();
}
```

### Validator Utilities

**Purpose**: Centralized form validation logic to ensure data integrity before submission.

**Validation Functions**:

```dart
class Validators {
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    if (!value.contains('@')) return 'Email must contain @';
    final parts = value.split('@');
    if (parts.length != 2) return 'Email must contain exactly one @';
    if (!parts[1].contains('.')) return 'Email domain must contain a period';
    if (value.contains(' ')) return 'Email cannot contain whitespace';
    return null;
  }
  
  static String? validatePassword(String? value, {int minLength = 8, int maxLength = 128}) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < minLength) return 'Password must be at least $minLength characters';
    if (value.length > maxLength) return 'Password must not exceed $maxLength characters';
    return null;
  }
  
  static String? validateConfirmPassword(String? value, String? password) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != password) return 'Passwords do not match';
    return null;
  }
  
  static String? validateDisplayName(String? value, {int maxLength = 100}) {
    if (value == null || value.isEmpty) return 'Display name is required';
    if (value.length > maxLength) return 'Display name must not exceed $maxLength characters';
    return null;
  }
  
  static String? validateBio(String? value, {int maxLength = 500}) {
    if (value != null && value.length > maxLength) {
      return 'Bio must not exceed $maxLength characters';
    }
    return null;
  }
  
  static String? validateUrl(String? value) {
    if (value == null || value.isEmpty) return null; // Optional field
    if (!value.startsWith('https://')) return 'URL must start with https://';
    return null;
  }
  
  static String? validateFundingAmount(String? value) {
    if (value == null || value.isEmpty) return 'Funding amount is required';
    final amount = double.tryParse(value);
    if (amount == null) return 'Invalid amount';
    if (amount <= 0) return 'Amount must be greater than 0';
    if (amount > 999999999.99) return 'Amount exceeds maximum allowed';
    return null;
  }
  
  static String? validateInvestmentRange(String? minValue, String? maxValue) {
    if (minValue == null || maxValue == null) return null;
    final min = double.tryParse(minValue);
    final max = double.tryParse(maxValue);
    if (min != null && max != null && min > max) {
      return 'Maximum must be greater than or equal to minimum';
    }
    return null;
  }
  
  static String? validateMessage(String? value, {int maxLength = 500}) {
    if (value == null || value.trim().isEmpty) return 'Message cannot be empty';
    if (value.length > maxLength) return 'Message must not exceed $maxLength characters';
    return null;
  }
  
  static String? validateText(String? value, {required String fieldName, int? maxLength, bool required = true}) {
    if (required && (value == null || value.isEmpty)) {
      return '$fieldName is required';
    }
    if (maxLength != null && value != null && value.length > maxLength) {
      return '$fieldName must not exceed $maxLength characters';
    }
    return null;
  }
}
```

### Error Handling Strategy

**Error Propagation**:

1. **Repository Layer**: Catches Firebase exceptions, wraps them in domain-specific exceptions with user-friendly messages
2. **Provider Layer**: Catches repository exceptions, updates AsyncValue state with error
3. **UI Layer**: Displays error messages from AsyncValue.error state using ErrorDisplay widget

**Custom Exception Types**:

```dart
class AuthException implements Exception {
  final String message;
  final String code;
  AuthException(this.message, this.code);
}

class NetworkException implements Exception {
  final String message;
  NetworkException(this.message);
}

class ValidationException implements Exception {
  final String message;
  final Map<String, String> fieldErrors;
  ValidationException(this.message, this.fieldErrors);
}

class PermissionException implements Exception {
  final String message;
  PermissionException(this.message);
}
```

**Error Display Strategy**:

- Inline field errors for validation failures
- Toast/snackbar for successful operations and transient errors
- Full-screen error widget for critical failures (network unavailable, permission denied)
- Retry button for recoverable errors (network timeout, Firestore failure)

---

## Data Models

### User Model

```dart
class User {
  final String uid;
  final String fullName;
  final String email;
  final String role; // 'entrepreneur', 'investor', 'admin'
  final String accountStatus; // 'active', 'blocked'
  final bool profileComplete;
  final DateTime createdAt;
  final String? fcmToken;
  
  User({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    required this.accountStatus,
    required this.profileComplete,
    required this.createdAt,
    this.fcmToken,
  });
  
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      uid: map['uid'] as String,
      fullName: map['fullName'] as String,
      email: map['email'] as String,
      role: map['role'] as String,
      accountStatus: map['accountStatus'] as String,
      profileComplete: map['profileComplete'] as bool,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      fcmToken: map['fcmToken'] as String?,
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'role': role,
      'accountStatus': accountStatus,
      'profileComplete': profileComplete,
      'createdAt': Timestamp.fromDate(createdAt),
      'fcmToken': fcmToken,
    };
  }
}
```

**Firestore Collection**: `users`

**Firestore Path**: `/users/{userId}`

### EntrepreneurProfile Model

```dart
class EntrepreneurProfile {
  final String userId;
  final String displayName;
  final String? profilePhotoUrl;
  final String bio;
  final String professionalBackground;
  final String location;
  final String? websiteUrl;
  final String? linkedInUrl;
  final DateTime updatedAt;
  
  EntrepreneurProfile({
    required this.userId,
    required this.displayName,
    this.profilePhotoUrl,
    required this.bio,
    required this.professionalBackground,
    required this.location,
    this.websiteUrl,
    this.linkedInUrl,
    required this.updatedAt,
  });
  
  factory EntrepreneurProfile.fromMap(Map<String, dynamic> map) {
    return EntrepreneurProfile(
      userId: map['userId'] as String,
      displayName: map['displayName'] as String,
      profilePhotoUrl: map['profilePhotoUrl'] as String?,
      bio: map['bio'] as String,
      professionalBackground: map['professionalBackground'] as String,
      location: map['location'] as String,
      websiteUrl: map['websiteUrl'] as String?,
      linkedInUrl: map['linkedInUrl'] as String?,
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'displayName': displayName,
      'profilePhotoUrl': profilePhotoUrl,
      'bio': bio,
      'professionalBackground': professionalBackground,
      'location': location,
      'websiteUrl': websiteUrl,
      'linkedInUrl': linkedInUrl,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
```

**Firestore Collection**: `entrepreneurProfiles`

**Firestore Path**: `/entrepreneurProfiles/{userId}`

### InvestorProfile Model

```dart
class InvestorProfile {
  final String userId;
  final String displayName;
  final String? profilePhotoUrl;
  final String bio;
  final String investorType; // 'angel', 'vc', 'private_equity', 'individual'
  final List<String> preferredIndustries;
  final double minInvestmentAmount;
  final double maxInvestmentAmount;
  final String currency;
  final DateTime updatedAt;
  
  InvestorProfile({
    required this.userId,
    required this.displayName,
    this.profilePhotoUrl,
    required this.bio,
    required this.investorType,
    required this.preferredIndustries,
    required this.minInvestmentAmount,
    required this.maxInvestmentAmount,
    required this.currency,
    required this.updatedAt,
  });
  
  factory InvestorProfile.fromMap(Map<String, dynamic> map) {
    return InvestorProfile(
      userId: map['userId'] as String,
      displayName: map['displayName'] as String,
      profilePhotoUrl: map['profilePhotoUrl'] as String?,
      bio: map['bio'] as String,
      investorType: map['investorType'] as String,
      preferredIndustries: List<String>.from(map['preferredIndustries'] as List),
      minInvestmentAmount: (map['minInvestmentAmount'] as num).toDouble(),
      maxInvestmentAmount: (map['maxInvestmentAmount'] as num).toDouble(),
      currency: map['currency'] as String,
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'displayName': displayName,
      'profilePhotoUrl': profilePhotoUrl,
      'bio': bio,
      'investorType': investorType,
      'preferredIndustries': preferredIndustries,
      'minInvestmentAmount': minInvestmentAmount,
      'maxInvestmentAmount': maxInvestmentAmount,
      'currency': currency,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
```

**Firestore Collection**: `investorProfiles`

**Firestore Path**: `/investorProfiles/{userId}`

### Proposal Model

```dart
class Proposal {
  final String? id;
  final String entrepreneurId;
  final String businessName;
  final String tagline;
  final String industry;
  final String category;
  final String description;
  final String problemStatement;
  final String solution;
  final String targetMarket;
  final String businessModel;
  final double fundingRequired;
  final String currency;
  final String businessStage; // 'idea', 'prototype', 'mvp', 'early_revenue', 'growth'
  final String useOfFunds;
  final String status; // 'draft', 'published', 'closed', 'removed'
  final String? businessLogoUrl;
  final String? proposalImageUrl;
  final List<String> supportingDocumentUrls;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  Proposal({
    this.id,
    required this.entrepreneurId,
    required this.businessName,
    required this.tagline,
    required this.industry,
    required this.category,
    required this.description,
    required this.problemStatement,
    required this.solution,
    required this.targetMarket,
    required this.businessModel,
    required this.fundingRequired,
    required this.currency,
    required this.businessStage,
    required this.useOfFunds,
    required this.status,
    this.businessLogoUrl,
    this.proposalImageUrl,
    required this.supportingDocumentUrls,
    required this.createdAt,
    required this.updatedAt,
  });
  
  factory Proposal.fromMap(Map<String, dynamic> map, String id) {
    return Proposal(
      id: id,
      entrepreneurId: map['entrepreneurId'] as String,
      businessName: map['businessName'] as String,
      tagline: map['tagline'] as String,
      industry: map['industry'] as String,
      category: map['category'] as String,
      description: map['description'] as String,
      problemStatement: map['problemStatement'] as String,
      solution: map['solution'] as String,
      targetMarket: map['targetMarket'] as String,
      businessModel: map['businessModel'] as String,
      fundingRequired: (map['fundingRequired'] as num).toDouble(),
      currency: map['currency'] as String,
      businessStage: map['businessStage'] as String,
      useOfFunds: map['useOfFunds'] as String,
      status: map['status'] as String,
      businessLogoUrl: map['businessLogoUrl'] as String?,
      proposalImageUrl: map['proposalImageUrl'] as String?,
      supportingDocumentUrls: List<String>.from(map['supportingDocumentUrls'] as List? ?? []),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'entrepreneurId': entrepreneurId,
      'businessName': businessName,
      'tagline': tagline,
      'industry': industry,
      'category': category,
      'description': description,
      'problemStatement': problemStatement,
      'solution': solution,
      'targetMarket': targetMarket,
      'businessModel': businessModel,
      'fundingRequired': fundingRequired,
      'currency': currency,
      'businessStage': businessStage,
      'useOfFunds': useOfFunds,
      'status': status,
      'businessLogoUrl': businessLogoUrl,
      'proposalImageUrl': proposalImageUrl,
      'supportingDocumentUrls': supportingDocumentUrls,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
```

**Firestore Collection**: `proposals`

**Firestore Path**: `/proposals/{proposalId}`

**Indexes Required**:
- `entrepreneurId` (ascending), `createdAt` (descending)
- `status` (ascending), `createdAt` (descending)
- `industry` (ascending), `status` (ascending), `createdAt` (descending)
- `businessStage` (ascending), `status` (ascending), `createdAt` (descending)

### InterestRequest Model

```dart
class InterestRequest {
  final String? id;
  final String investorId;
  final String entrepreneurId;
  final String proposalId;
  final String message;
  final String status; // 'pending', 'accepted', 'rejected', 'withdrawn'
  final DateTime submittedAt;
  final DateTime? respondedAt;
  
  InterestRequest({
    this.id,
    required this.investorId,
    required this.entrepreneurId,
    required this.proposalId,
    required this.message,
    required this.status,
    required this.submittedAt,
    this.respondedAt,
  });
  
  factory InterestRequest.fromMap(Map<String, dynamic> map, String id) {
    return InterestRequest(
      id: id,
      investorId: map['investorId'] as String,
      entrepreneurId: map['entrepreneurId'] as String,
      proposalId: map['proposalId'] as String,
      message: map['message'] as String,
      status: map['status'] as String,
      submittedAt: (map['submittedAt'] as Timestamp).toDate(),
      respondedAt: map['respondedAt'] != null 
          ? (map['respondedAt'] as Timestamp).toDate() 
          : null,
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'investorId': investorId,
      'entrepreneurId': entrepreneurId,
      'proposalId': proposalId,
      'message': message,
      'status': status,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'respondedAt': respondedAt != null ? Timestamp.fromDate(respondedAt!) : null,
    };
  }
}
```

**Firestore Collection**: `interestRequests`

**Firestore Path**: `/interestRequests/{requestId}`

**Indexes Required**:
- `entrepreneurId` (ascending), `submittedAt` (descending)
- `investorId` (ascending), `submittedAt` (descending)
- `proposalId` (ascending), `investorId` (ascending)

### Conversation Model

```dart
class Conversation {
  final String? id;
  final List<String> participantIds; // [entrepreneurId, investorId]
  final String proposalId;
  final String lastMessageText;
  final DateTime lastMessageTimestamp;
  final Map<String, int> unreadCounts; // {userId: unreadCount}
  final DateTime createdAt;
  
  Conversation({
    this.id,
    required this.participantIds,
    required this.proposalId,
    required this.lastMessageText,
    required this.lastMessageTimestamp,
    required this.unreadCounts,
    required this.createdAt,
  });
  
  factory Conversation.fromMap(Map<String, dynamic> map, String id) {
    return Conversation(
      id: id,
      participantIds: List<String>.from(map['participantIds'] as List),
      proposalId: map['proposalId'] as String,
      lastMessageText: map['lastMessageText'] as String,
      lastMessageTimestamp: (map['lastMessageTimestamp'] as Timestamp).toDate(),
      unreadCounts: Map<String, int>.from(map['unreadCounts'] as Map),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'participantIds': participantIds,
      'proposalId': proposalId,
      'lastMessageText': lastMessageText,
      'lastMessageTimestamp': Timestamp.fromDate(lastMessageTimestamp),
      'unreadCounts': unreadCounts,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
```

**Firestore Collection**: `conversations`

**Firestore Path**: `/conversations/{conversationId}`

**Indexes Required**:
- `participantIds` (array-contains), `lastMessageTimestamp` (descending)

### Message Model

```dart
class Message {
  final String? id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final Map<String, bool> readStatus; // {userId: hasRead}
  
  Message({
    this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.readStatus,
  });
  
  factory Message.fromMap(Map<String, dynamic> map, String id) {
    return Message(
      id: id,
      senderId: map['senderId'] as String,
      text: map['text'] as String,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      readStatus: Map<String, bool>.from(map['readStatus'] as Map),
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
      'readStatus': readStatus,
    };
  }
}
```

**Firestore Collection**: `messages` (subcollection of conversations)

**Firestore Path**: `/conversations/{conversationId}/messages/{messageId}`

**Indexes Required**:
- `timestamp` (ascending) — for chronological message ordering

### AppNotification Model

```dart
class AppNotification {
  final String? id;
  final String recipientId;
  final String type; // 'interest_request', 'request_accepted', 'request_rejected', 'new_message'
  final String title;
  final String body;
  final Map<String, dynamic> data; // Additional payload (proposalId, conversationId, etc.)
  final bool read;
  final DateTime createdAt;
  
  AppNotification({
    this.id,
    required this.recipientId,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    required this.read,
    required this.createdAt,
  });
  
  factory AppNotification.fromMap(Map<String, dynamic> map, String id) {
    return AppNotification(
      id: id,
      recipientId: map['recipientId'] as String,
      type: map['type'] as String,
      title: map['title'] as String,
      body: map['body'] as String,
      data: Map<String, dynamic>.from(map['data'] as Map),
      read: map['read'] as bool,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'recipientId': recipientId,
      'type': type,
      'title': title,
      'body': body,
      'data': data,
      'read': read,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
```

**Firestore Collection**: `notifications`

**Firestore Path**: `/notifications/{notificationId}`

**Indexes Required**:
- `recipientId` (ascending), `createdAt` (descending)
- `recipientId` (ascending), `read` (ascending), `createdAt` (descending)

### Report Model

```dart
class Report {
  final String? id;
  final String reporterId;
  final String subjectType; // 'user' or 'proposal'
  final String subjectId; // userId or proposalId
  final String reason;
  final String? description;
  final String status; // 'unresolved', 'resolved', 'dismissed'
  final DateTime submittedAt;
  final DateTime? resolvedAt;
  
  Report({
    this.id,
    required this.reporterId,
    required this.subjectType,
    required this.subjectId,
    required this.reason,
    this.description,
    required this.status,
    required this.submittedAt,
    this.resolvedAt,
  });
  
  factory Report.fromMap(Map<String, dynamic> map, String id) {
    return Report(
      id: id,
      reporterId: map['reporterId'] as String,
      subjectType: map['subjectType'] as String,
      subjectId: map['subjectId'] as String,
      reason: map['reason'] as String,
      description: map['description'] as String?,
      status: map['status'] as String,
      submittedAt: (map['submittedAt'] as Timestamp).toDate(),
      resolvedAt: map['resolvedAt'] != null 
          ? (map['resolvedAt'] as Timestamp).toDate() 
          : null,
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'reporterId': reporterId,
      'subjectType': subjectType,
      'subjectId': subjectId,
      'reason': reason,
      'description': description,
      'status': status,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }
}
```

**Firestore Collection**: `reports`

**Firestore Path**: `/reports/{reportId}`

**Indexes Required**:
- `status` (ascending), `submittedAt` (descending)

---

## Firestore Database Schema

### Collections Summary

| Collection | Purpose | Key Indexes |
|-----------|---------|-------------|
| `users` | User account data | `role` (asc), `accountStatus` (asc) |
| `entrepreneurProfiles` | Entrepreneur profile details | None required |
| `investorProfiles` | Investor profile details | None required |
| `proposals` | Business proposals | Multiple (see Proposal model) |
| `interestRequests` | Investor interest expressions | Multiple (see InterestRequest model) |
| `conversations` | Chat threads | `participantIds` (array), `lastMessageTimestamp` (desc) |
| `conversations/{id}/messages` | Individual messages | `timestamp` (asc) |
| `notifications` | In-app notifications | Multiple (see AppNotification model) |
| `reports` | User/proposal reports | `status` (asc), `submittedAt` (desc) |

### Security Rules Structure

**Core Principles**:
1. All collections require authentication
2. Users can read their own documents
3. Write access is restricted by ownership or role
4. Administrators have read/write access to all collections
5. Specific fields can be updated by specific roles (e.g., Entrepreneur can update InterestRequest.status)

**Firestore Security Rules** (firestore.rules):

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isAdmin() {
      return isAuthenticated() && 
             request.auth.token.get('admin', false) == true;
    }
    
    function isOwner(userId) {
      return isAuthenticated() && request.auth.uid == userId;
    }
    
    function isAccountActive() {
      return isAuthenticated() && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.accountStatus == 'active';
    }
    
    // Users collection
    match /users/{userId} {
      allow read: if isAuthenticated();
      allow create: if isAuthenticated() && isOwner(userId);
      allow update: if (isOwner(userId) && isAccountActive()) || isAdmin();
      allow delete: if false; // Users cannot be deleted, only blocked
    }
    
    // Entrepreneur profiles
    match /entrepreneurProfiles/{userId} {
      allow read: if isAuthenticated();
      allow write: if (isOwner(userId) && isAccountActive()) || isAdmin();
    }
    
    // Investor profiles
    match /investorProfiles/{userId} {
      allow read: if isAuthenticated();
      allow write: if (isOwner(userId) && isAccountActive()) || isAdmin();
    }
    
    // Proposals
    match /proposals/{proposalId} {
      allow read: if isAuthenticated() && 
                     (resource.data.status == 'published' || 
                      isOwner(resource.data.entrepreneurId) || 
                      isAdmin());
      allow create: if isAuthenticated() && 
                       isAccountActive() && 
                       isOwner(request.resource.data.entrepreneurId);
      allow update: if (isOwner(resource.data.entrepreneurId) && isAccountActive()) || 
                       isAdmin();
      allow delete: if (isOwner(resource.data.entrepreneurId) && isAccountActive()) || 
                       isAdmin();
    }
    
    // Interest requests
    match /interestRequests/{requestId} {
      allow read: if isAuthenticated() && 
                     (isOwner(resource.data.investorId) || 
                      isOwner(resource.data.entrepreneurId) || 
                      isAdmin());
      allow create: if isAuthenticated() && 
                       isAccountActive() && 
                       isOwner(request.resource.data.investorId);
      allow update: if (isOwner(resource.data.entrepreneurId) && 
                        isAccountActive() &&
                        request.resource.data.diff(resource.data).affectedKeys().hasOnly(['status', 'respondedAt'])) ||
                       (isOwner(resource.data.investorId) && 
                        isAccountActive() &&
                        request.resource.data.status == 'withdrawn' &&
                        request.resource.data.diff(resource.data).affectedKeys().hasOnly(['status'])) ||
                       isAdmin();
      allow delete: if false;
    }
    
    // Conversations
    match /conversations/{conversationId} {
      allow read: if isAuthenticated() && 
                     (request.auth.uid in resource.data.participantIds || isAdmin());
      allow create: if isAuthenticated() && 
                       isAccountActive() && 
                       request.auth.uid in request.resource.data.participantIds;
      allow update: if isAuthenticated() && 
                       isAccountActive() && 
                       request.auth.uid in resource.data.participantIds;
      allow delete: if false;
      
      // Messages subcollection
      match /messages/{messageId} {
        allow read: if isAuthenticated() && 
                       request.auth.uid in get(/databases/$(database)/documents/conversations/$(conversationId)).data.participantIds;
        allow create: if isAuthenticated() && 
                         isAccountActive() && 
                         request.auth.uid in get(/databases/$(database)/documents/conversations/$(conversationId)).data.participantIds &&
                         isOwner(request.resource.data.senderId);
        allow update: if isAuthenticated() && 
                         request.auth.uid in get(/databases/$(database)/documents/conversations/$(conversationId)).data.participantIds;
        allow delete: if false;
      }
    }
    
    // Notifications
    match /notifications/{notificationId} {
      allow read: if isAuthenticated() && 
                     (isOwner(resource.data.recipientId) || isAdmin());
      allow create: if isAuthenticated() || isAdmin(); // Backend can create notifications
      allow update: if isAuthenticated() && 
                       isOwner(resource.data.recipientId) && 
                       request.resource.data.diff(resource.data).affectedKeys().hasOnly(['read']);
      allow delete: if false;
    }
    
    // Reports
    match /reports/{reportId} {
      allow read: if isAdmin();
      allow create: if isAuthenticated() && 
                       isAccountActive() && 
                       isOwner(request.resource.data.reporterId);
      allow update: if isAdmin() && 
                       request.resource.data.diff(resource.data).affectedKeys().hasOnly(['status', 'resolvedAt']);
      allow delete: if false;
    }
  }
}
```

### Storage Security Rules

**Firebase Storage Rules** (storage.rules):

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return request.auth.uid == userId;
    }
    
    function isValidImage() {
      return request.resource.contentType.matches('image/(jpeg|png|webp)') &&
             request.resource.size < 5 * 1024 * 1024; // 5 MB
    }
    
    function isValidDocument() {
      return request.resource.contentType.matches('application/(pdf|vnd.openxmlformats-officedocument.wordprocessingml.document)') &&
             request.resource.size < 10 * 1024 * 1024; // 10 MB
    }
    
    // Profile photos: /{userId}/profile/{filename}
    match /{userId}/profile/{filename} {
      allow read: if isAuthenticated();
      allow write: if isAuthenticated() && isOwner(userId) && isValidImage();
      allow delete: if isAuthenticated() && isOwner(userId);
    }
    
    // Proposal files: /{userId}/proposals/{proposalId}/{filename}
    match /{userId}/proposals/{proposalId}/{filename} {
      allow read: if isAuthenticated();
      allow write: if isAuthenticated() && isOwner(userId) && 
                      (isValidImage() || isValidDocument());
      allow delete: if isAuthenticated() && isOwner(userId);
    }
  }
}
```

---

## UI/UX Design

### Material Design 3 Theme

**Theme Configuration**:

```dart
class AppTheme {
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF1976D2), // Primary blue
      brightness: Brightness.light,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      elevation: 0,
    ),
    cardTheme: CardTheme(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),
  );
  
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF1976D2),
      brightness: Brightness.dark,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      elevation: 0,
    ),
    cardTheme: CardTheme(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),
  );
}
```

**Color Roles**:

- **Primary**: Primary blue (#1976D2) for main actions (buttons, links, active states)
- **Secondary**: Generated from seed color for secondary actions and accents
- **Tertiary**: Generated from seed color for tertiary actions
- **Surface**: Background for cards and surfaces
- **Error**: Red for validation errors and destructive actions
- **On-Primary/Secondary/etc.**: Text colors for readability on colored backgrounds

### Screen Layouts

#### Authentication Screens

**Login Screen**:
- App logo at top (200x200)
- Email text field with email icon prefix
- Password text field with lock icon prefix and visibility toggle
- "Forgot Password?" link aligned right
- Elevated "Login" button (full width)
- Text divider: "Don't have an account?"
- Text button: "Sign Up"

**Registration Screen**:
- App logo at top (smaller, 150x150)
- Full Name text field with person icon prefix
- Email text field with email icon prefix
- Password text field with lock icon prefix and visibility toggle
- Confirm Password text field with lock icon prefix and visibility toggle
- Role selection: Segmented button (Entrepreneur | Investor)
- Elevated "Create Account" button (full width)
- Text: "Already have an account?" with "Login" text button

**Forgot Password Screen**:
- Back button in app bar
- Title: "Reset Password"
- Instructional text: "Enter your email to receive a password reset link"
- Email text field with email icon prefix
- Elevated "Send Reset Link" button (full width)

#### Dashboard Screens

**Entrepreneur Dashboard**:
- AppBar with title "Dashboard" and profile icon button
- Greeting card: "Welcome back, {displayName}"
- Summary cards in grid (2 columns):
  - Total Proposals (with status breakdown: Draft/Published/Closed)
  - Pending Interest Requests (with numeric badge)
- Section: "Recent Activity"
  - List of recent events (interest requests, accepted connections)
  - Each item: avatar, title, timestamp
  - "View All" button at bottom
- Bottom navigation bar: Dashboard, Proposals, Conversations, Notifications

**Investor Dashboard**:
- AppBar with title "Dashboard" and profile icon button
- Greeting card: "Welcome back, {displayName}"
- Summary cards in grid (2 columns):
  - Sent Requests (with status breakdown: Pending/Accepted/Rejected)
  - Active Conversations (count)
- Section: "Recommended Proposals"
  - Horizontal scrollable list of proposal cards (10 items)
  - Each card: business logo, name, tagline, funding amount, industry badge
- Bottom navigation bar: Dashboard, Discover, Conversations, Notifications

**Admin Dashboard**:
- AppBar with title "Admin Dashboard" and logout icon button
- Summary cards in grid (2 columns):
  - Total Users (count)
  - Published Proposals (count)
  - Unresolved Reports (count with warning color if > 0)
- Navigation cards (full width):
  - User Management (icon: people)
  - Proposal Moderation (icon: document)
  - Report Management (icon: flag)

#### Proposal Screens

**Proposal Discovery Feed** (Investor):
- AppBar with title "Discover" and filter icon button
- Search bar with search icon prefix
- Filter chips: Industry, Category, Business Stage, Funding Range (dismissible)
- List of proposal cards (paginated, 20 per page):
  - Business logo (left)
  - Business name (title, bold)
  - Tagline (subtitle)
  - Industry badge, Business stage badge
  - Funding amount (right, prominent)
  - Card taps navigate to Proposal Detail
- Floating action button: "Filters" (opens filter dialog)
- Loading indicator during fetch
- Empty state: "No proposals match your criteria"

**Proposal Detail Screen**:
- AppBar with back button and title (business name, truncated)
- Scrollable content:
  - Business logo (centered, 150x150)
  - Business name (title)
  - Tagline (subtitle, italic)
  - Badges: Industry, Category, Business Stage
  - Section divider
  - "About" section: Description (expandable if > 200 chars)
  - "Problem & Solution" section: Problem Statement, Solution
  - "Market & Model" section: Target Market, Business Model
  - "Funding Details" section: Funding Required (large text), Currency, Use of Funds
  - "Supporting Documents" section: List of document links (if any)
  - Section divider
  - Entrepreneur card: Profile photo, Display Name, "View Profile" button
- Bottom action bar (Investor only):
  - Elevated button: "Send Interest" (or status label: "Request Pending", "Connected", "Request Rejected")
- Admin only: Outlined button "Remove Proposal" (destructive)

**Proposal Form Screen** (Entrepreneur):
- AppBar with back button and title "Create Proposal" or "Edit Proposal"
- Form in scrollable content:
  - Business Logo picker (image, with preview)
  - Business Name text field (required)
  - Tagline text field (required)
  - Industry dropdown (required)
  - Category dropdown (required)
  - Description multi-line text field (required, 2000 max)
  - Problem Statement multi-line text field (1000 max)
  - Solution multi-line text field (1000 max)
  - Target Market multi-line text field (1000 max)
  - Business Model multi-line text field (1000 max)
  - Funding Required number field (required)
  - Currency dropdown (required)
  - Business Stage dropdown (required)
  - Use of Funds multi-line text field (1000 max)
  - Proposal Image picker (image, with preview)
  - Supporting Documents picker (up to 5 documents, with file name list)
  - Proposal Status dropdown (Draft/Published/Closed)
- Bottom action bar:
  - Elevated button: "Save Proposal"
  - Outlined button: "Cancel"

#### Profile Screens

**Entrepreneur Profile Form**:
- AppBar with back button and title "Create Profile" or "Edit Profile"
- Form in scrollable content:
  - Profile Photo picker (circular, 120x120, with camera icon overlay)
  - Display Name text field (required, 100 max)
  - Bio multi-line text field (required, 500 max)
  - Professional Background multi-line text field (1000 max)
  - Location text field (200 max)
  - Website URL text field (optional, 500 max, https:// prefix)
  - LinkedIn URL text field (optional, 500 max, https:// prefix)
- Bottom action bar:
  - Elevated button: "Save Profile"
  - Outlined button: "Cancel" (only if profile already exists)

**Investor Profile Form**:
- AppBar with back button and title "Create Profile" or "Edit Profile"
- Form in scrollable content:
  - Profile Photo picker (circular, 120x120, with camera icon overlay)
  - Display Name text field (required, 100 max)
  - Bio multi-line text field (required, 500 max)
  - Investor Type dropdown (required: Angel, VC, Private Equity, Individual)
  - Preferred Industries multi-select chips (required, 1-20 selections)
  - Minimum Investment Amount number field (required, > 0)
  - Maximum Investment Amount number field (required, >= min)
  - Currency dropdown (required)
- Bottom action bar:
  - Elevated button: "Save Profile"
  - Outlined button: "Cancel" (only if profile already exists)

**Public Profile View** (Entrepreneur or Investor):
- AppBar with back button and title "{displayName}"
- Profile photo (centered, 150x150)
- Display Name (title)
- Role badge (Entrepreneur or Investor)
- Bio (body text)
- If Entrepreneur:
  - Professional Background (expandable)
  - Location (with location icon)
  - Website link (if present, with link icon)
  - LinkedIn link (if present, with LinkedIn icon)
- If Investor:
  - Investor Type badge
  - Preferred Industries (chip list)
  - Investment Range: "{min} - {max} {currency}"

#### Interest Request Screens

**Interest Request List** (Entrepreneur):
- AppBar with back button and title "Interest Requests"
- List of request cards:
  - Investor profile photo (left)
  - Investor display name (title)
  - Proposal name (subtitle, with proposal icon)
  - Request message (body, expandable if > 100 chars)
  - Timestamp (caption, bottom right)
  - Status badge (Pending/Accepted/Rejected)
  - If Pending: Row of action buttons:
    - Filled tonal button: "Accept"
    - Outlined button: "Reject"
  - If Accepted or Rejected: Status label only
- Empty state: "No interest requests yet"

**Sent Requests List** (Investor):
- AppBar with back button and title "Sent Requests"
- List of request cards:
  - Entrepreneur profile photo (left)
  - Entrepreneur display name (title)
  - Proposal name (subtitle, with proposal icon)
  - Request message (body, expandable if > 100 chars)
  - Timestamp (caption, bottom right)
  - Status badge (Pending/Accepted/Rejected/Withdrawn)
  - If Pending: Outlined button "Withdraw"
- Empty state: "You have not sent any interest requests yet"

**Send Interest Dialog** (Investor):
- Dialog title: "Send Interest Request"
- Proposal name (subtitle, centered)
- Multi-line text field: "Introduce yourself and explain your interest" (500 max)
- Dialog actions:
  - Text button: "Cancel"
  - Elevated button: "Send Request"

#### Messaging Screens

**Conversation List**:
- AppBar with title "Conversations"
- List of conversation cards:
  - Other participant profile photo (left, circular)
  - Other participant display name (title)
  - Last message text (subtitle, truncated to 60 chars)
  - Timestamp (caption, top right)
  - Unread badge (numeric, bottom right, only if unread > 0)
- Card taps navigate to Chat screen
- Empty state: "No conversations yet"

**Chat Screen**:
- AppBar with back button, other participant profile photo, and other participant display name
- AppBar actions: Info icon (navigates to other participant's profile)
- Message list (scrollable, reversed so newest is at bottom):
  - Messages grouped by sender
  - User's messages: Right-aligned, primary color background, white text
  - Other's messages: Left-aligned, surface color background, on-surface text
  - Each message: Text content, timestamp (caption, below message)
  - Auto-scroll to bottom on new message
- Bottom input bar:
  - Multi-line text field (500 max, expandable up to 3 lines)
  - Send icon button (disabled if text is empty)

#### Notification Screens

**Notification List**:
- AppBar with title "Notifications" and "Mark all as read" action
- List of notification cards:
  - Icon based on type (interest, message, etc.)
  - Title (bold)
  - Body (subtitle)
  - Timestamp (caption)
  - Background color: Distinct for unread (light primary tint), normal for read
- Card taps: Mark as read, navigate to related screen
- Empty state: "No notifications yet"

#### Admin Screens

**User Management Screen**:
- AppBar with back button and title "User Management"
- Search bar with search icon prefix
- List of user cards:
  - Profile photo (left, circular)
  - Display name (title)
  - Email (subtitle)
  - Role badge (Entrepreneur/Investor)
  - Account status badge (Active/Blocked, with color coding)
- Card taps: Open user detail dialog
- User detail dialog:
  - User info (display name, email, role, account status, registration date)
  - Actions:
    - If Active: Elevated button "Block User"
    - If Blocked: Elevated button "Unblock User"

**Proposal Moderation Screen**:
- AppBar with back button and title "Proposal Moderation"
- Search bar with search icon prefix
- List of proposal cards (same as discovery feed, with additional info):
  - Entrepreneur name (caption below tagline)
  - Status badge (Draft/Published/Closed/Removed)
- Card taps: Open proposal detail with admin actions
- Proposal detail includes admin-only action: "Remove Proposal" (destructive, with confirmation)

**Report Management Screen**:
- AppBar with back button and title "Report Management"
- Filter chips: Status (Unresolved/Resolved/Dismissed)
- List of report cards:
  - Reporter display name (title)
  - Report subject (subtitle: "User: {name}" or "Proposal: {name}")
  - Reason (body, bold)
  - Description (body, expandable if present)
  - Timestamp (caption)
  - Status badge (Unresolved/Resolved/Dismissed)
- Card taps: Open report detail dialog
- Report detail dialog:
  - Full report details
  - Actions (if Unresolved):
    - Elevated button "Resolve"
    - Outlined button "Dismiss"

---

## Testing Strategy

### Unit Testing

**Coverage Requirements**:
- All Validator functions (100% coverage)
- All data model `fromMap` and `toMap` methods (100% coverage)
- All repository public methods (100% coverage)
- All service classes public methods (100% coverage)

**Unit Test Examples**:

**Validator Tests**:
```dart
group('Validators', () {
  group('validateEmail', () {
    test('valid email passes', () {
      expect(Validators.validateEmail('user@example.com'), isNull);
    });
    
    test('empty email fails', () {
      expect(Validators.validateEmail(''), 'Email is required');
    });
    
    test('email without @ fails', () {
      expect(Validators.validateEmail('userexample.com'), contains('@'));
    });
    
    test('email with multiple @ fails', () {
      expect(Validators.validateEmail('user@@example.com'), contains('exactly one'));
    });
    
    test('email domain without period fails', () {
      expect(Validators.validateEmail('user@example'), contains('period'));
    });
    
    test('email with whitespace fails', () {
      expect(Validators.validateEmail('user @example.com'), contains('whitespace'));
    });
  });
  
  // Additional validator tests...
});
```

**Model Serialization Tests**:
```dart
group('User Model', () {
  test('fromMap creates valid User instance', () {
    final map = {
      'uid': 'user123',
      'fullName': 'John Doe',
      'email': 'john@example.com',
      'role': 'entrepreneur',
      'accountStatus': 'active',
      'profileComplete': true,
      'createdAt': Timestamp.now(),
      'fcmToken': 'token123',
    };
    
    final user = User.fromMap(map);
    
    expect(user.uid, 'user123');
    expect(user.fullName, 'John Doe');
    expect(user.email, 'john@example.com');
    expect(user.role, 'entrepreneur');
    expect(user.accountStatus, 'active');
    expect(user.profileComplete, true);
    expect(user.fcmToken, 'token123');
  });
  
  test('toMap produces valid map', () {
    final user = User(
      uid: 'user123',
      fullName: 'John Doe',
      email: 'john@example.com',
      role: 'entrepreneur',
      accountStatus: 'active',
      profileComplete: true,
      createdAt: DateTime.now(),
      fcmToken: 'token123',
    );
    
    final map = user.toMap();
    
    expect(map['uid'], 'user123');
    expect(map['fullName'], 'John Doe');
    expect(map['email'], 'john@example.com');
    expect(map['role'], 'entrepreneur');
    expect(map['accountStatus'], 'active');
    expect(map['profileComplete'], true);
    expect(map['fcmToken'], 'token123');
  });
  
  test('round-trip serialization preserves all fields', () {
    final original = User(
      uid: 'user123',
      fullName: 'John Doe',
      email: 'john@example.com',
      role: 'entrepreneur',
      accountStatus: 'active',
      profileComplete: true,
      createdAt: DateTime.now(),
      fcmToken: 'token123',
    );
    
    final map = original.toMap();
    final deserialized = User.fromMap(map);
    
    expect(deserialized.uid, original.uid);
    expect(deserialized.fullName, original.fullName);
    expect(deserialized.email, original.email);
    expect(deserialized.role, original.role);
    expect(deserialized.accountStatus, original.accountStatus);
    expect(deserialized.profileComplete, original.profileComplete);
    expect(deserialized.fcmToken, original.fcmToken);
  });
});
```

### Widget Testing

**Coverage Requirements**:
- Login screen (form validation, navigation)
- Registration screen (form validation, navigation)
- Proposal card widget (display, tap interaction)
- Dashboard tab navigation (Entrepreneur and Investor)

**Widget Test Example**:

```dart
group('Login Screen Widget Tests', () {
  testWidgets('displays all required fields', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: LoginScreen()),
      ),
    );
    
    expect(find.byType(TextField), findsNWidgets(2)); // Email, Password
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
  });
  
  testWidgets('shows error when email is invalid', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: LoginScreen()),
      ),
    );
    
    await tester.enterText(find.byKey(Key('email_field')), 'invalidemail');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
    
    expect(find.text('Email must contain @'), findsOneWidget);
  });
  
  testWidgets('navigates to forgot password screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: LoginScreen(),
          routes: {
            '/forgot-password': (context) => ForgotPasswordScreen(),
          },
        ),
      ),
    );
    
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();
    
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
  });
});
```

### Integration Testing

**Coverage Requirements**:
1. **Entrepreneur Workflow**: Register → Create Profile → Create Proposal → View Interest Request → Accept Request → Open Conversation
2. **Investor Workflow**: Register → Create Profile → Browse Proposals → Send Interest Request → View Accepted Request → Open Conversation

**Integration Test Example**:

```dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  
  group('Entrepreneur Workflow Integration Test', () {
    testWidgets('complete entrepreneur flow', (tester) async {
      // Setup Firebase emulator
      await Firebase.initializeApp();
      
      await tester.pumpWidget(ProviderScope(child: MyApp()));
      await tester.pumpAndSettle();
      
      // 1. Register
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      
      await tester.enterText(find.byKey(Key('fullName_field')), 'Test Entrepreneur');
      await tester.enterText(find.byKey(Key('email_field')), 'entrepreneur@test.com');
      await tester.enterText(find.byKey(Key('password_field')), 'password123');
      await tester.enterText(find.byKey(Key('confirmPassword_field')), 'password123');
      await tester.tap(find.text('Entrepreneur'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Account'));
      await tester.pumpAndSettle(Duration(seconds: 3));
      
      // 2. Create Profile
      expect(find.text('Create Profile'), findsOneWidget);
      await tester.enterText(find.byKey(Key('displayName_field')), 'Test Entrepreneur');
      await tester.enterText(find.byKey(Key('bio_field')), 'Serial entrepreneur');
      await tester.enterText(find.byKey(Key('location_field')), 'San Francisco');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Profile'));
      await tester.pumpAndSettle(Duration(seconds: 3));
      
      // 3. Navigate to Dashboard
      expect(find.text('Dashboard'), findsOneWidget);
      
      // 4. Create Proposal
      await tester.tap(find.text('Proposals'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      
      await tester.enterText(find.byKey(Key('businessName_field')), 'Test Business');
      await tester.enterText(find.byKey(Key('tagline_field')), 'Innovative solution');
      // ... fill remaining proposal fields
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Proposal'));
      await tester.pumpAndSettle(Duration(seconds: 3));
      
      // 5. Verify proposal appears in list
      expect(find.text('Test Business'), findsOneWidget);
    });
  });
}
```

---

## Security Considerations

### Authentication Security

1. **Password Requirements**: Minimum 8 characters, maximum 128 characters enforced at validation layer
2. **Email Verification**: Firebase Authentication handles email verification; app should prompt users to verify email after registration (future enhancement)
3. **Session Management**: Firebase Authentication manages session tokens; tokens automatically refresh
4. **Account Lockout**: Firebase Authentication provides built-in rate limiting and abuse prevention
5. **Role Assignment**: Administrator role is assigned exclusively via Firebase Admin SDK or Cloud Functions, never through client-side code

### Data Access Security

1. **Firestore Security Rules**: Enforce ownership and role-based access at the database level
2. **Storage Security Rules**: Restrict file access to owners and authenticated users
3. **Custom Claims**: Use Firebase custom claims for Administrator role verification
4. **Data Validation**: Validate all user input at the client before submission, and enforce validation rules in Firestore security rules
5. **Sensitive Data**: Never store passwords in Firestore; Firebase Authentication handles password hashing

### File Upload Security

1. **File Type Validation**: Accept only JPEG, PNG, WebP for images; PDF, DOCX for documents
2. **File Size Limits**: Enforce 5 MB for images, 10 MB for documents at both client and Storage security rules
3. **Path Isolation**: Store user files under paths prefixed with their UID to prevent unauthorized access
4. **Malware Scanning**: Consider integrating Cloud Functions with antivirus scanning for uploaded files (future enhancement)

### Network Security

1. **HTTPS Only**: Firebase services enforce HTTPS for all connections
2. **API Key Protection**: Restrict Firebase API keys to specific platforms (Android, iOS) in Firebase Console
3. **Error Messages**: Avoid exposing stack traces or internal error codes to users
4. **Rate Limiting**: Firebase Authentication and Firestore have built-in rate limiting; monitor usage for abuse

---

## Error Handling

### Client-Side Error Handling

**Error Categories**:

1. **Validation Errors**: Inline field errors displayed immediately during form input
2. **Network Errors**: Toast/snackbar with retry option
3. **Permission Errors**: Full-screen error with explanation and navigation to login
4. **Timeout Errors**: Cancel operation after 30 seconds, display timeout message with retry
5. **Unknown Errors**: Generic error message with log ID for support

**Error Display Components**:

```dart
// Inline field error (TextFormField)
TextFormField(
  validator: (value) => Validators.validateEmail(value),
  decoration: InputDecoration(
    labelText: 'Email',
    errorText: errorText, // Provided by form state
  ),
);

// Snackbar for transient errors
ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(
    content: Text(errorMessage),
    action: SnackBarAction(
      label: 'Retry',
      onPressed: () => retryOperation(),
    ),
  ),
);

// Full-screen error widget for critical failures
class ErrorDisplay extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
          SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: Text('Retry'),
            ),
          ],
        ],
      ),
    );
  }
}
```

### Backend Error Handling

**Firebase Exception Mapping**:

```dart
class ExceptionHandler {
  static String getErrorMessage(Exception exception) {
    if (exception is FirebaseAuthException) {
      switch (exception.code) {
        case 'email-already-in-use':
          return 'An account with this email already exists.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-not-found':
        case 'wrong-password':
          return 'Invalid email or password.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'network-request-failed':
          return 'No internet connection. Please check your network.';
        default:
          return 'Authentication failed. Please try again.';
      }
    } else if (exception is FirebaseException) {
      switch (exception.code) {
        case 'permission-denied':
          return 'You do not have permission to perform this action.';
        case 'unavailable':
          return 'Service temporarily unavailable. Please try again.';
        case 'deadline-exceeded':
          return 'Request timed out. Please try again.';
        default:
          return 'An error occurred. Please try again.';
      }
    } else if (exception is NetworkException) {
      return exception.message;
    } else if (exception is ValidationException) {
      return exception.message;
    }
    return 'An unexpected error occurred. Please try again.';
  }
}
```

---

## Performance Considerations

### Data Fetching Optimization

1. **Pagination**: Load proposals in batches of 20 items using Firestore `limit()` and `startAfter()`
2. **Lazy Loading**: Load conversation messages only when chat screen is opened
3. **Stream Subscriptions**: Use `autoDispose` on StreamProviders to automatically cancel subscriptions when widgets are disposed
4. **Query Indexing**: Create composite indexes for frequently queried fields (see Data Models section)

### Image Optimization

1. **Compression**: Compress images before upload using `flutter_image_compress` package
2. **Thumbnails**: Store and display thumbnail versions of large images (future enhancement)
3. **Caching**: Use `cached_network_image` package for automatic image caching
4. **Lazy Loading**: Load images on-demand using `ListView.builder` for proposal lists

### State Management Optimization

1. **Provider Scoping**: Use `autoDispose` to automatically dispose providers when no longer needed
2. **Selective Rebuilds**: Use `select` on providers to rebuild only when specific fields change
3. **Memoization**: Cache expensive computations using Riverpod's built-in memoization
4. **Debouncing**: Debounce search input to reduce Firestore query frequency (300ms delay)

### Network Optimization

1. **Offline Persistence**: Enable Firestore offline persistence for cached reads
2. **Batch Writes**: Group multiple Firestore writes into batch operations where possible
3. **Connection Pooling**: Firebase SDK handles connection pooling automatically
4. **Conditional Fetches**: Use Firestore's `where()` clauses to filter data at the server

---

## Deployment and Configuration

### Firebase Project Setup

1. **Create Firebase Project**: Via Firebase Console
2. **Enable Authentication**: Email/Password provider
3. **Create Firestore Database**: Production mode, with security rules deployed
4. **Create Storage Bucket**: With security rules deployed
5. **Enable Cloud Messaging**: Configure FCM for push notifications
6. **Register Apps**: Register Android and iOS apps, download `google-services.json` and `GoogleService-Info.plist`
7. **Deploy Security Rules**: Deploy Firestore and Storage security rules via Firebase CLI
8. **Create Composite Indexes**: Deploy required indexes for Firestore queries

### Flutter App Configuration

1. **Install FlutterFire CLI**: `dart pub global activate flutterfire_cli`
2. **Configure Firebase**: `flutterfire configure` (generates `firebase_options.dart`)
3. **Install Dependencies**: Run `flutter pub get`
4. **Configure Platform-Specific Files**:
   - Android: Place `google-services.json` in `android/app/`
   - iOS: Place `GoogleService-Info.plist` in `ios/Runner/`
5. **FCM Configuration**:
   - Android: Update `AndroidManifest.xml` with FCM intent filters
   - iOS: Enable Push Notifications capability, upload APNs certificates to Firebase

### Environment Configuration

**Development Environment**:
- Use Firebase Emulator Suite for local development
- Enable debug logging
- Disable FCM (use console logs instead)

**Production Environment**:
- Use production Firebase project
- Disable debug logging
- Enable FCM with production certificates
- Enable Crashlytics for error reporting (future enhancement)

### Build and Release

**Android**:
1. Configure app signing in `android/app/build.gradle`
2. Create release keystore
3. Build release APK: `flutter build apk --release`
4. Build App Bundle: `flutter build appbundle --release`
5. Upload to Google Play Console

**iOS**:
1. Configure signing in Xcode
2. Create provisioning profiles
3. Build release IPA: `flutter build ipa --release`
4. Upload to App Store Connect via Xcode or Transporter

---

## Future Enhancements

1. **Email Verification**: Prompt users to verify email after registration
2. **Social Authentication**: Google, Apple, Facebook sign-in
3. **Advanced Search**: Full-text search using Algolia or ElasticSearch
4. **Analytics**: Firebase Analytics for user behavior tracking
5. **Crashlytics**: Automatic crash reporting and diagnostics
6. **Deep Linking**: Direct links to proposals and conversations
7. **In-App Notifications**: Local notifications for real-time events
8. **Image Thumbnails**: Generate and store thumbnail versions of uploaded images
9. **Video Support**: Allow video uploads for proposal pitches
10. **Multi-Language Support**: Internationalization (i18n) for multiple languages
11. **Dark Mode Toggle**: User preference for theme selection
12. **Proposal Bookmarks**: Allow investors to save proposals for later review
13. **Advanced Filtering**: Saved filter presets, location-based filtering
14. **Investor Portfolio**: Investor dashboard showing investment history
15. **Entrepreneur Metrics**: Analytics on proposal views, interest requests
16. **Payment Integration**: In-app premium features or subscription model
17. **Recommendation Engine**: ML-based proposal recommendations for investors
18. **Video Calls**: Integrate video conferencing for investor-entrepreneur meetings
19. **Document Signing**: E-signature integration for investment agreements
20. **Referral System**: Incentivize user growth through referral program

---

## Glossary

- **AsyncNotifier**: Riverpod class for managing asynchronous state with built-in loading and error states
- **Firebase Custom Claims**: Metadata attached to Firebase Auth tokens for role-based access control
- **Firestore**: Cloud-hosted NoSQL document database from Firebase
- **GoRouter**: Declarative routing package for Flutter supporting deep linking and navigation guards
- **Material Design 3**: Latest version of Google's design system for building modern UIs
- **Provider**: Riverpod class for exposing read-only dependencies
- **Riverpod**: State management library for Flutter emphasizing compile-time safety and testability
- **Security Rules**: Server-side rules defining read/write permissions for Firestore and Storage
- **StreamProvider**: Riverpod provider that listens to a stream and exposes the latest value
- **Widget Tree**: Hierarchical structure of Flutter UI components

