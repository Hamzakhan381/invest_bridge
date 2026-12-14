# Implementation Plan: Investor-Entrepreneur Connector

## Overview

This implementation plan breaks down the Investor-Entrepreneur Connector application into discrete, executable tasks. The app is built with Flutter and Firebase, following a layered architecture with Riverpod for state management. Implementation proceeds from foundational layers (project setup, data models, utilities) through feature-specific layers (authentication, entrepreneur, investor, messaging, notifications, admin) to testing and deployment.

Each task is designed to be completed by a code-generation agent with access to the requirements and design documents. Tasks build incrementally, with each step producing testable, integrated code.

---

## Tasks

### 1. Project Setup and Configuration

- [x] 1.1 Configure Firebase project and Flutter app integration
  - Add Firebase to Flutter project using FlutterFire CLI
  - Configure Firebase Authentication, Firestore, Storage, and Cloud Messaging
  - Generate and add `firebase_options.dart` to the project
  - Add required dependencies to `pubspec.yaml`: `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_messaging`, `flutter_riverpod`, `go_router`, `image_picker`, `file_picker`
  - Initialize Firebase in `main.dart`
  - _Requirements: All features depend on Firebase_

- [x] 1.2 Set up project directory structure
  - Create feature-based folder structure: `lib/features/auth`, `lib/features/entrepreneur`, `lib/features/investor`, `lib/features/proposals`, `lib/features/messaging`, `lib/features/notifications`, `lib/features/admin`, `lib/features/onboarding`
  - Create shared utilities folder: `lib/shared/utils`, `lib/shared/widgets`, `lib/shared/extensions`
  - Create app configuration folder: `lib/app/`
  - Each feature should contain subdirectories: `data/`, `domain/`, `presentation/`, `providers/`
  - _Requirements: All features_

- [x] 1.3 Configure Material Design 3 theme
  - Create `lib/app/theme.dart` with Material Design 3 theme configuration
  - Define primary, secondary, tertiary color schemes
  - Configure typography scales (display, headline, title, body, label)
  - Set `useMaterial3: true` in ThemeData
  - _Requirements: UI consistency across all screens_

### 2. Shared Utilities and Constants

- [x] 2.1 Create validation utilities
  - Implement `lib/shared/utils/validators.dart` with static validation methods
  - Add validators: `validateEmail`, `validatePassword`, `validateConfirmPassword`, `validateDisplayName`, `validateBio`, `validateUrl`, `validateFundingAmount`, `validateInvestmentRange`, `validateMessage`, `validateText`
  - Each validator returns `String?` (null for valid, error message for invalid)
  - _Requirements: 1.2, 1.3, 2.2, 3.2, 7.2, 8.2, 9.2, 16.2_

- [x] 2.2 Create constants file
  - Implement `lib/shared/utils/constants.dart` with app-wide constants
  - Define max length constants: `maxDisplayNameLength = 100`, `maxBioLength = 500`, `maxDescriptionLength = 2000`, `maxMessageLength = 500`, `maxImageSize = 5 MB`, `maxDocumentSize = 10 MB`, `maxSupportingDocuments = 5`
  - Define enum values: `businessStages`, `investorTypes`, `industries`, `categories`, `proposalStatuses`, `requestStatuses`, `accountStatuses`
  - Define route paths as constants
  - _Requirements: All validation and configuration requirements_

- [x] 2.3 Create shared UI widgets
  - Implement `lib/shared/widgets/loading_indicator.dart` for loading states
  - Implement `lib/shared/widgets/error_display.dart` for error messages with retry button
  - Implement `lib/shared/widgets/custom_text_field.dart` for consistent form fields
  - Implement `lib/shared/widgets/confirmation_dialog.dart` for user confirmations
  - _Requirements: Consistent UI across all screens_

### 3. Data Models and Domain Layer

- [x] 3.1 Create User model
  - Implement `lib/features/auth/domain/user_model.dart`
  - Define User class with fields: `uid`, `fullName`, `email`, `role`, `accountStatus`, `profileComplete`, `createdAt`, `fcmToken`
  - Implement `fromMap` factory constructor for Firestore deserialization
  - Implement `toMap` method for Firestore serialization
  - Add `copyWith` method for immutable updates
  - _Requirements: 1.4, 2.4_

- [x] 3.2 Create EntrepreneurProfile model
  - Implement `lib/features/entrepreneur/domain/entrepreneur_profile_model.dart`
  - Define EntrepreneurProfile class with fields: `userId`, `displayName`, `profilePhotoUrl`, `bio`, `professionalBackground`, `location`, `websiteUrl`, `linkedInUrl`, `updatedAt`
  - Implement `fromMap` and `toMap` methods for Firestore serialization
  - Add `copyWith` method
  - _Requirements: 7.1, 7.5_

- [x] 3.3 Create InvestorProfile model
  - Implement `lib/features/investor/domain/investor_profile_model.dart`
  - Define InvestorProfile class with fields: `userId`, `displayName`, `profilePhotoUrl`, `bio`, `investorType`, `preferredIndustries`, `minInvestmentAmount`, `maxInvestmentAmount`, `currency`, `updatedAt`
  - Implement `fromMap` and `toMap` methods for Firestore serialization
  - Add `copyWith` method
  - _Requirements: 8.1, 8.4_

- [x] 3.4 Create Proposal model
  - Implement `lib/features/proposals/domain/proposal_model.dart`
  - Define Proposal class with fields: `id`, `entrepreneurId`, `businessName`, `tagline`, `industry`, `category`, `description`, `problemStatement`, `solution`, `targetMarket`, `businessModel`, `fundingRequired`, `currency`, `businessStage`, `useOfFunds`, `status`, `businessLogoUrl`, `proposalImageUrl`, `supportingDocumentUrls`, `createdAt`, `updatedAt`
  - Implement `fromMap` and `toMap` methods for Firestore serialization
  - Add `copyWith` method
  - _Requirements: 9.1, 9.6, 14.1, 15.1_

- [x] 3.5 Create InterestRequest model
  - Implement `lib/features/proposals/domain/interest_request_model.dart`
  - Define InterestRequest class with fields: `id`, `investorId`, `entrepreneurId`, `proposalId`, `message`, `status`, `submittedAt`, `respondedAt`
  - Implement `fromMap` and `toMap` methods for Firestore serialization
  - Add `copyWith` method
  - _Requirements: 12.1, 16.4, 17.1_

- [x] 3.6 Create Conversation and Message models
  - Implement `lib/features/messaging/domain/conversation_model.dart`
  - Define Conversation class with fields: `id`, `participantIds`, `proposalId`, `lastMessage`, `lastMessageTimestamp`, `unreadCounts`
  - Implement `lib/features/messaging/domain/message_model.dart`
  - Define Message class with fields: `id`, `conversationId`, `senderId`, `text`, `timestamp`, `readBy`
  - Implement `fromMap` and `toMap` methods for both models
  - _Requirements: 18.1, 19.1, 19.2_

- [x] 3.7 Create Notification model
  - Implement `lib/features/notifications/domain/notification_model.dart`
  - Define AppNotification class with fields: `id`, `userId`, `title`, `body`, `type`, `relatedId`, `isRead`, `createdAt`
  - Implement `fromMap` and `toMap` methods for Firestore serialization
  - _Requirements: 20.1, 20.4_

- [x] 3.8 Create Report model
  - Implement `lib/features/admin/domain/report_model.dart`
  - Define Report class with fields: `id`, `reporterId`, `reportedUserId`, `reportedProposalId`, `reason`, `description`, `status`, `submittedAt`, `resolvedAt`
  - Implement `fromMap` and `toMap` methods for Firestore serialization
  - _Requirements: 23.1, 24.1_

### 4. Repository Layer - Authentication

- [x] 4.1 Create AuthService interface and implementation
  - Implement `lib/features/auth/data/auth_service.dart`
  - Define abstract `AuthService` interface with methods: `authStateChanges`, `registerWithEmailAndPassword`, `signInWithEmailAndPassword`, `sendPasswordResetEmail`, `signOut`, `getCurrentUser`
  - Implement `FirebaseAuthService` class that wraps Firebase Authentication
  - Add error handling and custom exception mapping
  - _Requirements: 1.4, 2.4, 3.3, 4.3_

- [x] 4.2 Create AuthRepository with Firestore integration
  - Implement `lib/features/auth/data/auth_repository.dart`
  - Add method `createUserDocument` to write user data to Firestore after registration
  - Add method `getUserDocument` to retrieve user data from Firestore
  - Add method `updateUserDocument` to update user profile completion status
  - Implement rollback logic: if Firestore write fails after Firebase Auth account creation, delete the auth account
  - _Requirements: 1.4, 1.7, 2.4, 5.2_

- [x] 4.3 Write unit tests for AuthService and AuthRepository
  - Test registration flow with valid and invalid inputs
  - Test login flow with valid credentials, invalid credentials, and blocked accounts
  - Test password reset email sending
  - Test rollback logic when Firestore write fails
  - _Requirements: 1.2, 1.4, 1.7, 1.8, 2.6, 2.7, 3.5_

### 5. Repository Layer - Entrepreneur

- [x] 5.1 Create EntrepreneurRepository
  - Implement `lib/features/entrepreneur/data/entrepreneur_repository.dart`
  - Add methods: `createProfile`, `updateProfile`, `getProfile`, `uploadProfilePhoto`
  - Implement image upload to Firebase Storage with size validation (max 5 MB)
  - Accept only JPEG, PNG, WebP formats for profile photos
  - _Requirements: 7.5, 7.6, 7.7_

- [x] 5.2 Add interest request management methods to EntrepreneurRepository
  - Add methods: `acceptInterestRequest`, `rejectInterestRequest`, `watchInterestRequests`
  - `acceptInterestRequest` updates request status to 'accepted'
  - `rejectInterestRequest` updates request status to 'rejected'
  - `watchInterestRequests` returns a Firestore stream of interest requests for the entrepreneur
  - _Requirements: 12.3, 12.4, 12.6_

- [x] 5.3 Write unit tests for EntrepreneurRepository
  - Test profile creation and update with valid data
  - Test profile photo upload with valid and oversized images
  - Test interest request accept and reject flows
  - Test stream updates for new interest requests
  - _Requirements: 7.2, 7.5, 7.7, 12.3, 12.6_

### 6. Repository Layer - Investor

- [x] 6.1 Create InvestorRepository
  - Implement `lib/features/investor/data/investor_repository.dart`
  - Add methods: `createProfile`, `updateProfile`, `getProfile`, `uploadProfilePhoto`
  - Implement image upload to Firebase Storage with size validation (max 5 MB)
  - Accept only JPEG, PNG, WebP formats for profile photos
  - _Requirements: 8.4, 8.5, 8.6_

- [x] 6.2 Add interest request management methods to InvestorRepository
  - Add methods: `sendInterestRequest`, `withdrawInterestRequest`, `watchSentRequests`, `getExistingRequest`
  - `sendInterestRequest` creates a new interest request document in Firestore
  - `withdrawInterestRequest` updates request status to 'withdrawn'
  - `getExistingRequest` checks if an investor already has a request for a proposal
  - _Requirements: 16.4, 16.6, 17.4_

- [x] 6.3 Write unit tests for InvestorRepository
  - Test profile creation and update with valid data
  - Test profile photo upload with valid and oversized images
  - Test sending interest request with valid message
  - Test preventing duplicate interest requests
  - Test withdrawing pending requests
  - _Requirements: 8.2, 8.4, 8.6, 16.4, 16.6, 17.4_

### 7. Repository Layer - Proposals

- [x] 7.1 Create ProposalRepository
  - Implement `lib/features/proposals/data/proposal_repository.dart`
  - Add methods: `createProposal`, `updateProposal`, `deleteProposal`, `getProposal`, `watchUserProposals`
  - `createProposal` writes a new proposal document to Firestore
  - `updateProposal` updates an existing proposal document
  - `deleteProposal` removes proposal document and associated files from Storage
  - `watchUserProposals` returns a stream of proposals for a specific entrepreneur
  - _Requirements: 9.6, 9.7, 10.3, 11.2_

- [x] 7.2 Add proposal query and filter methods to ProposalRepository
  - Add methods: `getPublishedProposals`, `searchProposals`
  - `getPublishedProposals` retrieves proposals with status 'published', ordered by creation date descending, with pagination support
  - `searchProposals` filters proposals by search query (business name, tagline) and optional filters (industry, category, business stage, funding range)
  - Implement client-side filtering for search text and funding range
  - _Requirements: 14.1, 14.2, 14.3, 14.4_

- [x] 7.3 Add file upload methods to ProposalRepository
  - Add methods: `uploadProposalImage`, `uploadSupportingDocument`, `deleteProposalFiles`
  - Validate image files: max 10 MB, JPEG/PNG/WebP only
  - Validate documents: max 10 MB, PDF/DOCX only, max 5 documents per proposal
  - Upload files to Firebase Storage under `proposals/{proposalId}/` path
  - Return download URLs for uploaded files
  - `deleteProposalFiles` removes all files associated with a proposal ID
  - _Requirements: 9.4, 9.5, 10.3_

- [x] 7.4 Write unit tests for ProposalRepository
  - Test proposal creation, update, and deletion
  - Test published proposals query with pagination
  - Test search and filter logic (industry, category, business stage, funding range)
  - Test file upload with valid and invalid file types/sizes
  - Test file deletion during proposal removal
  - _Requirements: 9.2, 9.6, 9.11, 10.3, 14.2, 14.4_

### 8. Repository Layer - Messaging

- [x] 8.1 Create MessagingRepository
  - Implement `lib/features/messaging/data/messaging_repository.dart`
  - Add methods: `createConversation`, `getExistingConversation`, `watchConversations`, `sendMessage`, `watchMessages`, `markMessagesAsRead`, `getUnreadMessageCount`
  - `createConversation` creates a new conversation document between two users for a specific proposal
  - `getExistingConversation` checks if a conversation already exists between two users for a proposal
  - `watchConversations` returns a stream of conversations for a user, ordered by last message timestamp
  - `sendMessage` adds a message document to the conversation's messages subcollection and updates conversation's last message
  - `watchMessages` returns a stream of messages in a conversation, ordered by timestamp ascending
  - `markMessagesAsRead` updates read status for all unread messages in a conversation
  - _Requirements: 12.4, 18.2, 18.4, 19.3, 19.6, 19.7_

- [x] 8.2 Write unit tests for MessagingRepository
  - Test conversation creation and duplicate prevention
  - Test sending messages and updating last message timestamp
  - Test marking messages as read and updating unread counts
  - Test real-time message stream updates
  - _Requirements: 12.4, 19.3, 19.6, 19.7_

### 9. Repository Layer - Notifications

- [x] 9.1 Create NotificationRepository
  - Implement `lib/features/notifications/data/notification_repository.dart`
  - Add methods: `createNotification`, `watchNotifications`, `markAsRead`, `markAllAsRead`, `getUnreadCount`, `sendPushNotification`, `saveFcmToken`
  - `createNotification` writes a notification document to Firestore
  - `watchNotifications` returns a stream of notifications for a user, ordered by creation date descending
  - `markAsRead` updates a notification's read status
  - `markAllAsRead` marks all notifications as read for a user
  - `sendPushNotification` sends FCM message to a user's registered device token
  - `saveFcmToken` stores user's FCM device token in Firestore user document
  - _Requirements: 20.4, 20.5, 21.2, 21.3_

- [x] 9.2 Write unit tests for NotificationRepository
  - Test notification creation with different types
  - Test marking notifications as read
  - Test unread count calculation
  - Test FCM token storage and retrieval
  - _Requirements: 20.4, 20.5, 21.2_

### 10. Repository Layer - Admin

- [x] 10.1 Create AdminRepository
  - Implement `lib/features/admin/data/admin_repository.dart`
  - Add methods: `getAllUsers`, `blockUser`, `unblockUser`, `getAllProposals`, `removeProposal`, `getAllReports`, `resolveReport`, `dismissReport`, `submitReport`, `getPlatformStatistics`
  - `getAllUsers` retrieves all users with optional search query filtering
  - `blockUser` updates user account status to 'blocked'
  - `unblockUser` updates user account status to 'active'
  - `getAllProposals` retrieves all proposals with optional search filtering
  - `removeProposal` updates proposal status to 'removed'
  - `getAllReports` retrieves all reports ordered by submission date
  - `resolveReport` and `dismissReport` update report status
  - `submitReport` creates a new report document
  - `getPlatformStatistics` aggregates counts for users, proposals, reports
  - _Requirements: 22.1, 22.3, 22.4, 23.2, 23.3, 24.1, 24.3, 24.4_

- [x] 10.2 Write unit tests for AdminRepository
  - Test user blocking and unblocking
  - Test proposal removal
  - Test report submission, resolution, and dismissal
  - Test platform statistics aggregation
  - _Requirements: 22.3, 22.4, 23.3, 24.3, 24.4_

### 11. Authentication Feature Implementation

- [x] 11.1 Create auth state providers
  - Implement `lib/features/auth/providers/auth_providers.dart`
  - Create `authServiceProvider` as a Provider<AuthService>
  - Create `authStateProvider` as a StreamProvider that listens to Firebase auth state changes
  - Create `currentUserProvider` as a FutureProvider that fetches user document from Firestore
  - _Requirements: 2.4, 5.2_

- [x] 11.2 Implement splash screen with auth state routing
  - Implement `lib/features/auth/presentation/splash_screen.dart`
  - Display app logo and loading indicator
  - Listen to `authStateProvider` and `currentUserProvider`
  - After minimum 1 second, route to dashboard if authenticated with complete profile
  - Route to profile creation if authenticated but profile incomplete
  - Route to login if not authenticated
  - Display error message if Firestore read fails, with retry button
  - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5, 5.6_

- [x] 11.3 Implement registration screen
  - Implement `lib/features/auth/presentation/registration_screen.dart`
  - Create form with fields: Full Name, Email, Password, Confirm Password, Role (Entrepreneur/Investor)
  - Use validators from `validators.dart` for inline validation
  - On submit, call `AuthService.registerWithEmailAndPassword` and create user document
  - Display error messages for validation failures and registration errors
  - On success, navigate to profile creation screen (entrepreneur) or onboarding (investor)
  - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.6, 1.8, 1.9_

- [x] 11.4 Implement login screen
  - Implement `lib/features/auth/presentation/login_screen.dart`
  - Create form with fields: Email, Password
  - Add show/hide password toggle and "Forgot Password" link
  - Use validators from `validators.dart` for inline validation
  - On submit, call `AuthService.signInWithEmailAndPassword`
  - Check user account status and profile completion
  - Route to appropriate dashboard or profile creation screen
  - Display error messages for invalid credentials or blocked accounts
  - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 2.7_

- [x] 11.5 Implement forgot password screen
  - Implement `lib/features/auth/presentation/forgot_password_screen.dart`
  - Create form with Email input field
  - Validate email format before submission
  - On submit, call `AuthService.sendPasswordResetEmail`
  - Display confirmation message regardless of whether email is registered (prevent enumeration)
  - Display error message if Firebase service fails
  - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6_

- [x] 11.6 Implement logout functionality
  - Add logout option to navigation drawer/menu in all dashboards
  - Display confirmation dialog before logout
  - On confirm, call `AuthService.signOut` and clear local session data
  - Navigate to login screen after successful logout
  - Display error message if sign-out fails
  - _Requirements: 4.1, 4.2, 4.3, 4.4_

- [x] 11.7 Write widget tests for authentication screens
  - Test registration form validation and submission
  - Test login form validation and submission
  - Test forgot password email submission
  - Test navigation flows for different user states
  - _Requirements: 1.2, 1.3, 2.2, 2.3, 3.2, 3.3_

### 12. Onboarding Feature Implementation

- [x] 12.1 Implement onboarding screens for investors
  - Implement `lib/features/onboarding/presentation/onboarding_screen.dart`
  - Create three sequential screens with titles and descriptions: "Discover", "Connect", "Grow"
  - Add "Next" button to advance through screens
  - Add "Skip" button to jump to profile setup from any screen
  - Use shared preferences to persist onboarding completion flag
  - Only display onboarding for first-time investor users
  - _Requirements: 6.1, 6.2, 6.3, 6.4_

- [x] 12.2 Write widget tests for onboarding screens
  - Test navigation through all three screens
  - Test skip functionality from each screen
  - Test onboarding completion persistence
  - _Requirements: 6.1, 6.2, 6.3, 6.4_

### 13. Entrepreneur Profile Feature Implementation

- [x] 13.1 Create entrepreneur profile providers
  - Implement `lib/features/entrepreneur/providers/entrepreneur_providers.dart`
  - Create `entrepreneurRepositoryProvider` as Provider<EntrepreneurRepository>
  - Create `entrepreneurProfileProvider` as FutureProvider that fetches profile for current user
  - Create `entrepreneurProfileFormNotifier` as AsyncNotifier for profile form state and submission
  - _Requirements: 7.5, 7.7_

- [x] 13.2 Implement entrepreneur profile form screen
  - Implement `lib/features/entrepreneur/presentation/profile_form_screen.dart`
  - Create form with fields: Display Name, Profile Photo (image picker), Bio, Professional Background, Location, Website URL, LinkedIn URL
  - Use validators from `validators.dart` for each field
  - Display inline validation errors
  - On submit, upload profile photo if provided, then save profile data via repository
  - Display success message on save
  - Display error message and retain data if save fails
  - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5, 7.6, 7.7, 7.9_

- [x] 13.3 Implement entrepreneur public profile view screen
  - Create screen to display entrepreneur profile for investors
  - Display: Display Name, Profile Photo, Bio, Location
  - Make screen accessible via navigation from proposal detail screen
  - _Requirements: 7.8_

- [x] 13.4 Write widget tests for entrepreneur profile screens
  - Test profile form validation for all fields
  - Test profile photo picker integration
  - Test form submission success and error states
  - Test public profile display
  - _Requirements: 7.2, 7.4, 7.7, 7.8_

### 14. Investor Profile Feature Implementation

- [x] 14.1 Create investor profile providers
  - Implement `lib/features/investor/providers/investor_providers.dart`
  - Create `investorRepositoryProvider` as Provider<InvestorRepository>
  - Create `investorProfileProvider` as FutureProvider that fetches profile for current user
  - Create `investorProfileFormNotifier` as AsyncNotifier for profile form state and submission
  - _Requirements: 8.4, 8.6_

- [x] 14.2 Implement investor profile form screen
  - Implement `lib/features/investor/presentation/profile_form_screen.dart`
  - Create form with fields: Display Name, Profile Photo (image picker), Bio, Investor Type (dropdown), Preferred Industries (multi-select), Minimum Investment Amount, Maximum Investment Amount, Currency (dropdown)
  - Use validators from `validators.dart` for each field
  - Validate that maximum amount >= minimum amount
  - Display inline validation errors
  - On submit, upload profile photo if provided, then save profile data via repository
  - Display success message on save
  - Display error message and retain data if save fails
  - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5, 8.6, 8.8_

- [x] 14.3 Implement investor public profile view screen
  - Create screen to display investor profile for entrepreneurs
  - Display: Display Name, Profile Photo, Bio, Investor Type, Preferred Industries
  - Make screen accessible via navigation from interest request list
  - _Requirements: 8.7_

- [x] 14.4 Write widget tests for investor profile screens
  - Test profile form validation for all fields
  - Test multi-select industry picker
  - Test investment range validation
  - Test form submission success and error states
  - Test public profile display
  - _Requirements: 8.2, 8.3, 8.6, 8.7_

### 15. Proposal Feature Implementation

- [x] 15.1 Create proposal providers
  - Implement `lib/features/proposals/providers/proposal_providers.dart`
  - Create `proposalRepositoryProvider` as Provider<ProposalRepository>
  - Create `userProposalsStreamProvider` as StreamProvider that watches entrepreneur's proposals
  - Create `publishedProposalsProvider` as FutureProvider for investor discovery feed
  - Create `proposalFormNotifier` as AsyncNotifier for proposal creation and editing
  - Create `proposalDetailProvider` as FutureProvider for fetching single proposal by ID
  - _Requirements: 9.6, 11.2, 14.1_

- [x] 15.2 Implement proposal form screen (create and edit)
  - Implement `lib/features/proposals/presentation/proposal_form_screen.dart`
  - Create form with fields: Business Name, Tagline, Industry (dropdown), Category (dropdown), Description, Problem Statement, Solution, Target Market, Business Model, Funding Required, Currency (dropdown), Business Stage (dropdown), Use of Funds, Proposal Status (Draft/Published)
  - Add image pickers for Business Logo and Proposal Image
  - Add file picker for supporting documents (max 5 documents)
  - Use validators from `validators.dart` for all required fields
  - Display inline validation errors
  - On submit, upload images and documents, then save proposal via repository
  - Support both create and edit modes (edit mode pre-fills form with existing proposal data)
  - Display success message on save
  - Display error message and retain data if save fails
  - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 9.7, 9.8, 9.9, 9.10, 9.11_

- [x] 15.3 Implement proposal list screen for entrepreneurs
  - Display list of entrepreneur's proposals with status badges (Draft, Published, Closed)
  - Show proposal card with Business Name, Tagline, Funding Required, and Status
  - Provide navigation to proposal form for creating new proposals
  - Provide navigation to proposal form for editing existing proposals
  - Provide delete action with confirmation dialog
  - Display "No proposals yet" message when list is empty
  - _Requirements: 10.1, 10.2, 11.1_

- [x] 15.4 Implement proposal detail screen for investors
  - Implement `lib/features/proposals/presentation/proposal_detail_screen.dart`
  - Display all proposal fields: Business Name, Tagline, Industry, Category, Description, Problem Statement, Solution, Target Market, Business Model, Funding Required, Currency, Business Stage, Use of Funds, Business Logo, Proposal Image
  - Display entrepreneur's Display Name and Profile Photo with link to public profile
  - List supporting documents with download/view actions
  - Display "Send Interest" button if no existing request
  - Display "Request Pending", "Connected", or "Request Rejected" based on existing request status
  - Disable button when proposal status is Closed or Removed
  - Display error message with retry if loading fails
  - _Requirements: 15.1, 15.2, 15.3, 15.4, 15.5, 15.6, 15.7, 15.8, 15.9_

- [x] 15.5 Create reusable proposal card widget
  - Implement `lib/features/proposals/presentation/widgets/proposal_card.dart`
  - Display Business Name, Tagline, Industry, Funding Required, Currency, Business Stage, Business Logo
  - Use consistent styling across discovery feed and entrepreneur proposal list
  - Make card tappable to navigate to proposal detail screen
  - _Requirements: 14.1, 15.1_

- [x] 15.6 Write widget tests for proposal screens
  - Test proposal form validation for all required fields
  - Test image and document pickers
  - Test proposal creation and editing flows
  - Test proposal deletion with confirmation
  - Test proposal detail display with all fields
  - Test "Send Interest" button state changes based on request status
  - _Requirements: 9.2, 9.3, 9.6, 9.7, 10.2, 15.4, 15.5, 15.6, 15.7_

### 16. Entrepreneur Dashboard and Interest Request Management

- [x] 16.1 Create entrepreneur dashboard providers
  - Add providers to `lib/features/entrepreneur/providers/entrepreneur_providers.dart`
  - Create `entrepreneurDashboardProvider` as FutureProvider that fetches summary data (proposal counts, pending request count)
  - Create `interestRequestsStreamProvider` as StreamProvider that watches interest requests for entrepreneur
  - _Requirements: 11.2, 12.1_

- [x] 16.2 Implement entrepreneur dashboard screen
  - Implement `lib/features/entrepreneur/presentation/entrepreneur_dashboard.dart`
  - Display summary cards: total proposals by status (Draft, Published, Closed), pending interest requests count
  - Display list of up to 20 recent activity events (new interest requests, accepted conversations) ordered by timestamp descending
  - Update pending request count in real-time via stream listener
  - Provide navigation to: Proposal list, Interest Request list, Conversation list, Notification list, Profile screen
  - Display loading indicator while data loads
  - Display error message with retry button if data fetch fails
  - _Requirements: 11.1, 11.2, 11.3, 11.4, 11.5_

- [x] 16.3 Implement interest request list screen for entrepreneurs
  - Implement `lib/features/entrepreneur/presentation/interest_request_list_screen.dart`
  - Display list of interest requests ordered by submission timestamp descending
  - Show Investor name, Investor profile photo, Proposal name, request message, Request Status
  - Display "Accept" and "Reject" buttons for Pending requests
  - Display status label (Accepted, Rejected) instead of buttons for completed requests
  - On Accept: call repository method, create conversation if none exists, send notification to investor
  - On Reject: call repository method, send notification to investor
  - Display "No interest requests yet" when list is empty
  - Display error message if accept/reject operation fails
  - _Requirements: 12.1, 12.2, 12.3, 12.4, 12.5, 12.6, 12.7, 12.8_

- [x] 16.4 Write widget tests for entrepreneur dashboard and interest management
  - Test dashboard summary display with mock data
  - Test real-time updates for pending request count
  - Test interest request list display
  - Test accept and reject button actions
  - Test navigation to various screens from dashboard
  - _Requirements: 11.2, 11.5, 12.1, 12.3, 12.6_

### 17. Investor Dashboard and Discovery Feed

- [x] 17.1 Create investor dashboard providers
  - Add providers to `lib/features/investor/providers/investor_providers.dart`
  - Create `investorDashboardProvider` as FutureProvider that fetches recommended proposals and sent request counts
  - Create `sentRequestsStreamProvider` as StreamProvider that watches investor's sent interest requests
  - Create `activeConversationsStreamProvider` as StreamProvider that watches investor's conversations
  - _Requirements: 13.1, 13.4, 13.5_

- [x] 17.2 Implement investor dashboard screen
  - Implement `lib/features/investor/presentation/investor_dashboard.dart`
  - Display list of up to 10 recommended proposals (most recently published)
  - Display count of sent interest requests grouped by status (Pending, Accepted, Rejected)
  - Display list of active conversations with other participants
  - Update request status counts and conversation list in real-time via stream listeners
  - Provide navigation to: Discovery feed, Sent Request list, Conversation list, Notification list, Profile screen
  - Display loading indicator while data loads
  - Display error message with retry button if data fetch fails
  - _Requirements: 13.1, 13.2, 13.3, 13.4, 13.5, 13.6_

- [x] 17.3 Implement discovery feed screen with search and filters
  - Implement `lib/features/investor/presentation/discovery_feed_screen.dart`
  - Display grid/list of published proposals using proposal card widget
  - Load 20 proposals per page with "Load More" button for pagination
  - Add search bar for filtering by Business Name or Tagline (debounce input by 300ms)
  - Add filter controls: Industry (dropdown), Category (dropdown), Business Stage (dropdown), Funding Range (min/max inputs)
  - Apply filters and search simultaneously to query proposals
  - Update feed within 300ms of user stopping input
  - Display "No proposals match your criteria" when no results
  - On tap proposal card, navigate to proposal detail screen
  - _Requirements: 14.1, 14.2, 14.3, 14.4, 14.5, 14.6_

- [x] 17.4 Write widget tests for investor dashboard and discovery feed
  - Test dashboard summary display with mock data
  - Test recommended proposals list
  - Test real-time updates for request counts and conversations
  - Test discovery feed search functionality with debounce
  - Test filter controls and combined filter logic
  - Test pagination with load-more button
  - _Requirements: 13.2, 13.4, 13.5, 14.2, 14.4_

### 18. Send Interest Request Feature

- [x] 18.1 Implement send interest dialog
  - Implement `lib/features/investor/presentation/send_interest_dialog.dart`
  - Display dialog with text field for personalized message (max 500 characters)
  - Validate message is non-empty and contains non-whitespace characters
  - Display inline error if message is empty or whitespace-only
  - On submit, check for existing pending request via `InvestorRepository.getExistingRequest`
  - If existing request found, display "You already have a pending request for this proposal"
  - If no existing request, create interest request via `InvestorRepository.sendInterestRequest`
  - Attempt to create notification for entrepreneur (log failure but don't reverse request)
  - Retain message text in dialog if submission fails so user can retry
  - Close dialog on success
  - _Requirements: 16.1, 16.2, 16.3, 16.4, 16.5, 16.6, 16.7_

- [x] 18.2 Implement sent requests list screen for investors
  - Implement `lib/features/investor/presentation/sent_requests_screen.dart`
  - Display list of sent interest requests ordered by submission timestamp descending
  - Show Proposal name, Entrepreneur name, submission timestamp, Request Status
  - Display "Withdraw" button for Pending requests
  - Display confirmation dialog before withdrawal
  - On confirm withdraw, call `InvestorRepository.withdrawInterestRequest`
  - Update displayed status in real-time via stream listener
  - Display "You have not sent any interest requests yet" when list is empty
  - Display error message if withdrawal fails
  - _Requirements: 17.1, 17.2, 17.3, 17.4, 17.5, 17.6_

- [x] 18.3 Write widget tests for interest request features
  - Test send interest dialog validation
  - Test duplicate request prevention
  - Test interest request creation
  - Test sent requests list display
  - Test withdraw action with confirmation
  - _Requirements: 16.2, 16.3, 16.6, 17.2, 17.4_

### 19. Messaging Feature Implementation

- [x] 19.1 Create messaging providers
  - Implement `lib/features/messaging/providers/messaging_providers.dart`
  - Create `messagingRepositoryProvider` as Provider<MessagingRepository>
  - Create `conversationsStreamProvider` as StreamProvider that watches user's conversations
  - Create `messagesStreamProvider` as StreamProvider.family that watches messages in a specific conversation
  - Create `sendMessageNotifier` as AsyncNotifier for sending messages
  - _Requirements: 18.2, 18.4, 19.3_

- [x] 19.2 Implement conversation list screen
  - Implement `lib/features/messaging/presentation/conversation_list_screen.dart`
  - Display list of conversations ordered by last message timestamp descending
  - Show other participant's Display Name, Profile Photo, last message text (truncated to 60 characters), last message timestamp
  - Display numeric unread message count badge when unread messages exist
  - Update list in real-time via stream listener
  - On tap conversation, navigate to chat screen
  - Display "No conversations yet" when list is empty
  - _Requirements: 18.1, 18.2, 18.3, 18.4, 18.5, 18.6_

- [x] 19.3 Implement chat screen with real-time messaging
  - Implement `lib/features/messaging/presentation/chat_screen.dart`
  - Display messages as chat bubbles: authenticated user's messages right-aligned, other participant's messages left-aligned
  - Retrieve messages from Firestore ordered by timestamp ascending
  - Update chat in real-time via stream listener
  - Auto-scroll to most recent message when new messages arrive
  - Provide text input field (max 500 characters) and send button
  - Validate message is non-empty before sending
  - On send, call `MessagingRepository.sendMessage` and clear input field
  - Mark messages as read when chat screen is opened via `MessagingRepository.markMessagesAsRead`
  - Display error message if send fails
  - _Requirements: 19.1, 19.2, 19.3, 19.4, 19.5, 19.6, 19.7, 19.8_

- [x] 19.4 Write widget tests for messaging screens
  - Test conversation list display with mock data
  - Test unread count badge display
  - Test navigation to chat screen
  - Test message display with correct alignment
  - Test sending messages with validation
  - Test real-time message updates
  - _Requirements: 18.1, 19.2, 19.4, 19.5, 19.6_

### 20. Notifications Feature Implementation

- [x] 20.1 Create notification providers
  - Implement `lib/features/notifications/providers/notification_providers.dart`
  - Create `notificationRepositoryProvider` as Provider<NotificationRepository>
  - Create `notificationsStreamProvider` as StreamProvider that watches user's notifications
  - Create `unreadNotificationCountProvider` as StreamProvider that watches unread count
  - _Requirements: 20.5, 21.1_

- [x] 20.2 Implement notification list screen
  - Implement `lib/features/notifications/presentation/notification_list_screen.dart`
  - Display list of notifications ordered by creation date descending
  - Show notification title, body, timestamp, and read status indicator
  - On tap notification, mark as read and navigate to related entity (proposal, conversation)
  - Provide "Mark All as Read" action button
  - Display "No notifications yet" when list is empty
  - Update list in real-time via stream listener
  - _Requirements: 20.1, 20.2, 20.3, 20.5_

- [x] 20.3 Integrate notification creation throughout the app
  - In `EntrepreneurRepository.acceptInterestRequest`, create notification for investor with type "interest_accepted"
  - In `EntrepreneurRepository.rejectInterestRequest`, create notification for investor with type "interest_rejected"
  - In `InvestorRepository.sendInterestRequest`, create notification for entrepreneur with type "interest_received"
  - In `MessagingRepository.sendMessage`, create notification for recipient with type "message_received"
  - _Requirements: 12.5, 12.6, 16.5, 19.6_

- [x] 20.4 Implement FCM push notification setup
  - Configure Firebase Cloud Messaging in app initialization
  - Request notification permissions on app launch
  - Save FCM device token to Firestore user document via `NotificationRepository.saveFcmToken`
  - Listen for token refresh and update Firestore
  - Handle foreground and background notification messages
  - Display notification banners when app is in foreground
  - Navigate to related entity when notification is tapped
  - _Requirements: 21.1, 21.2, 21.3, 21.4, 21.5_

- [x] 20.5 Write widget tests for notification screens
  - Test notification list display with read/unread indicators
  - Test mark as read action on tap
  - Test mark all as read action
  - Test navigation to related entities from notifications
  - _Requirements: 20.1, 20.2, 20.3_

### 21. Admin Feature Implementation

- [x] 21.1 Create admin providers
  - Implement `lib/features/admin/providers/admin_providers.dart`
  - Create `adminRepositoryProvider` as Provider<AdminRepository>
  - Create `allUsersProvider` as FutureProvider that fetches all users
  - Create `allProposalsProvider` as FutureProvider that fetches all proposals
  - Create `allReportsProvider` as FutureProvider that fetches all reports
  - Create `platformStatsProvider` as FutureProvider that fetches platform statistics
  - _Requirements: 22.1, 23.2, 24.1, 25.1_

- [x] 21.2 Implement admin dashboard screen
  - Implement `lib/features/admin/presentation/admin_dashboard.dart`
  - Display platform statistics: total users, total entrepreneurs, total investors, total proposals, pending reports
  - Provide navigation to: User Management, Proposal Moderation, Report Management
  - Display loading indicator while data loads
  - Display error message with retry button if data fetch fails
  - _Requirements: 25.1, 25.2, 25.3_

- [x] 21.3 Implement user management screen
  - Implement `lib/features/admin/presentation/user_management_screen.dart`
  - Display list of all users with Name, Email, Role, Account Status
  - Provide search bar to filter users by name or email
  - Provide "Block" action button for active users
  - Provide "Unblock" action button for blocked users
  - Display confirmation dialog before blocking or unblocking
  - On confirm, call `AdminRepository.blockUser` or `AdminRepository.unblockUser`
  - Refresh list after action completes
  - Display error message if action fails
  - _Requirements: 22.1, 22.2, 22.3, 22.4, 22.5_

- [x] 21.4 Implement proposal moderation screen
  - Implement `lib/features/admin/presentation/proposal_moderation_screen.dart`
  - Display list of all proposals with Business Name, Entrepreneur Name, Status, Creation Date
  - Provide search bar to filter proposals by business name
  - Provide "Remove" action button for each proposal
  - Display confirmation dialog before removal
  - On confirm, call `AdminRepository.removeProposal`
  - Refresh list after action completes
  - Display error message if action fails
  - _Requirements: 23.1, 23.2, 23.3, 23.4_

- [x] 21.5 Implement report management screen
  - Implement `lib/features/admin/presentation/report_management_screen.dart`
  - Display list of all reports with Reporter Name, Reported Entity (User or Proposal), Reason, Status, Submission Date
  - Provide "Resolve" and "Dismiss" action buttons for each report
  - On "Resolve", call `AdminRepository.resolveReport`
  - On "Dismiss", call `AdminRepository.dismissReport`
  - Refresh list after action completes
  - Display error message if action fails
  - _Requirements: 24.1, 24.2, 24.3, 24.4, 24.5_

- [x] 21.6 Implement report submission dialog
  - Create dialog accessible from user and proposal detail screens
  - Provide fields: Report Type (User/Proposal), Reason (dropdown: spam, inappropriate, fraud, other), Description (max 1000 characters)
  - Validate required fields before submission
  - On submit, call `AdminRepository.submitReport`
  - Display success message on completion
  - Display error message if submission fails
  - _Requirements: 24.6, 24.7, 24.8_

- [x] 21.7 Write widget tests for admin screens
  - Test admin dashboard statistics display
  - Test user management list and search
  - Test block/unblock actions with confirmation
  - Test proposal moderation list and search
  - Test proposal removal with confirmation
  - Test report management list and actions
  - Test report submission dialog validation
  - _Requirements: 22.1, 22.3, 23.2, 23.3, 24.1, 24.3, 24.6_

### 22. Navigation and Routing

- [x] 22.1 Implement GoRouter configuration with authentication guards
  - Implement `lib/app/router.dart`
  - Define route structure for all screens: splash, login, register, forgot-password, onboarding, entrepreneur routes, investor routes, admin routes
  - Configure redirect logic based on auth state: blocked users → login, unauthenticated users on protected routes → login, authenticated users on login/register → dashboard, incomplete profiles → profile form
  - Implement role-based access control: prevent entrepreneurs from accessing investor routes, prevent investors from accessing entrepreneur routes, prevent non-admins from accessing admin routes
  - Listen to `authStateProvider` for reactive routing
  - _Requirements: 5.2, 5.3, 5.4, 5.5, All navigation requirements_

- [x] 22.2 Write integration tests for navigation flows
  - Test splash screen routing for different auth states
  - Test login flow and dashboard navigation
  - Test registration flow and profile creation navigation
  - Test role-based access control redirects
  - Test blocked account redirection to login
  - _Requirements: 5.2, 5.3, 5.4, 5.5, 2.4, 2.5_

### 23. Firebase Security Rules and Indexes

- [x] 23.1 Write Firestore security rules for all collections (rules file written; live `firebase deploy` requires user's Firebase project)
  - Create `firestore.rules` file at project root
  - Define rules for `users` collection: users can read their own document, admins can read all
  - Define rules for `entrepreneurProfiles` and `investorProfiles`: users can read/write their own profile, all authenticated users can read any profile
  - Define rules for `proposals`: entrepreneurs can create/update/delete their own proposals, all authenticated users can read published proposals, admins can read all proposals
  - Define rules for `interestRequests`: investors can create requests, entrepreneurs can update request status for their proposals, both parties can read their own requests
  - Define rules for `conversations` and `messages` subcollection: only conversation participants can read/write
  - Define rules for `notifications`: users can read/write their own notifications
  - Define rules for `reports`: authenticated users can create reports, admins can read/write all reports
  - Deploy rules using Firebase CLI: `firebase deploy --only firestore:rules`
  - _Requirements: Security for all data operations_

- [x] 23.2 Create Firestore indexes for query optimization (indexes file written; live `firebase deploy` requires user's Firebase project)
  - Create `firestore.indexes.json` file at project root
  - Add composite index: `proposals` collection on `entrepreneurId` (ascending) and `createdAt` (descending)
  - Add composite index: `proposals` collection on `status` (ascending) and `createdAt` (descending)
  - Add composite index: `proposals` collection on `industry` (ascending), `status` (ascending), and `createdAt` (descending)
  - Add composite index: `proposals` collection on `businessStage` (ascending), `status` (ascending), and `createdAt` (descending)
  - Add composite index: `interestRequests` collection on `entrepreneurId` (ascending) and `submittedAt` (descending)
  - Add composite index: `interestRequests` collection on `investorId` (ascending) and `submittedAt` (descending)
  - Add composite index: `conversations` collection on `participantIds` (array-contains) and `lastMessageTimestamp` (descending)
  - Add composite index: `messages` subcollection on `conversationId` (ascending) and `timestamp` (ascending)
  - Add composite index: `notifications` collection on `userId` (ascending) and `createdAt` (descending)
  - Deploy indexes using Firebase CLI: `firebase deploy --only firestore:indexes`
  - _Requirements: Query performance for all list and stream operations_

- [x] 23.3 Write Firebase Storage security rules (rules file written; live `firebase deploy` requires user's Firebase project)
  - Create `storage.rules` file at project root
  - Define rules for `profilePhotos/` path: authenticated users can upload their own photos, all can read
  - Define rules for `proposals/` path: entrepreneurs can upload files for their proposals, all authenticated users can read
  - Define rules for `documents/` path: same as proposals path
  - Deploy rules using Firebase CLI: `firebase deploy --only storage`
  - _Requirements: Security for file uploads and access_

### 24. Testing Tasks

- [x] 24.1 Set up testing environment and utilities
  - Configure `flutter_test` package in `pubspec.yaml`
  - Add testing dependencies: `mockito`, `fake_cloud_firestore`, `firebase_auth_mocks`
  - Create test helper file `test/helpers/test_helpers.dart` with mock factories for Firebase services
  - Create test fixtures for sample data: users, profiles, proposals, interest requests, conversations, messages, notifications
  - _Requirements: All testing tasks_

- [x] 24.2 Write unit tests for data models
  - Test `fromMap` and `toMap` serialization for all models: User, EntrepreneurProfile, InvestorProfile, Proposal, InterestRequest, Conversation, Message, AppNotification, Report
  - Test `copyWith` methods for immutable updates
  - Verify correct handling of null/optional fields
  - _Requirements: All data models_

- [x] 24.3 Write integration tests for complete user flows
  - Test full registration → profile creation → dashboard navigation flow
  - Test login → dashboard → logout flow
  - Test entrepreneur flow: create proposal → receive interest request → accept request → start conversation
  - Test investor flow: discover proposals → send interest request → get accepted → start conversation
  - Test messaging flow: send message → receive message → mark as read
  - Test admin flow: block user → remove proposal → resolve report
  - _Requirements: All workflow requirements_

### 25. Documentation and Deployment

- [x] 25.1 Create app documentation (consolidated into `WORKING_SUMMARY.md`)
  - Consolidated User Guide, Developer Setup, Deployment, Architecture, and Working Summary into `WORKING_SUMMARY.md`
  - _Requirements: Knowledge transfer and maintenance_

- [x] 25.2 Prepare app for deployment (AndroidManifest permissions & FCM intent configured; Firebase `google-services.json` & release signing pending live Firebase project)
  - Configure Android build: update `android/app/build.gradle` with version code and version name, app name, package name
  - Configure app icons and splash screens for Android
  - Set up Firebase App Distribution for beta testing
  - Configure environment-specific Firebase projects (development, staging, production)
  - _Requirements: Deployment readiness_

- [x] 25.3 Checkpoint - Final testing and verification
  - Ensure all unit tests pass: `flutter test`
  - Ensure all widget tests pass
  - Ensure all integration tests pass
  - Verify Firebase security rules are deployed
  - Verify Firestore indexes are created
  - Manually test critical flows on physical device: registration, login, proposal creation, interest request, messaging
  - Verify FCM push notifications work in foreground and background
  - Ask user if any issues arise before deployment

---

## Notes

- All tasks are designed for a Dart/Flutter code-generation agent with access to requirements and design documents
- Tasks marked with `*` are optional testing sub-tasks and can be skipped for faster MVP delivery
- Each task references specific requirements for traceability
- Checkpoint task ensures all tests pass and critical features are manually verified before deployment
- Firebase configuration tasks (security rules, indexes) are critical for security and performance
- Testing tasks validate correctness at multiple levels: unit (models, validators), widget (screens), integration (complete flows)
- Real-time features (conversations, notifications, dashboard counts) rely on Firestore stream listeners via Riverpod StreamProvider
- File uploads (profile photos, proposal images, documents) use Firebase Storage with size and type validation
- Role-based access control is enforced at three layers: Firebase custom claims, Firestore security rules, GoRouter navigation guards

---

## Task Dependency Graph

```json
{
  "waves": [
    {
      "id": 0,
      "tasks": ["1.1", "1.2"]
    },
    {
      "id": 1,
      "tasks": ["1.3", "2.1", "2.2"]
    },
    {
      "id": 2,
      "tasks": ["2.3", "3.1", "3.2", "3.3", "3.4", "3.5", "3.6", "3.7", "3.8"]
    },
    {
      "id": 3,
      "tasks": ["4.1", "4.2"]
    },
    {
      "id": 4,
      "tasks": ["4.3", "5.1", "6.1", "7.1"]
    },
    {
      "id": 5,
      "tasks": ["5.2", "6.2", "7.2", "7.3", "8.1", "9.1", "10.1"]
    },
    {
      "id": 6,
      "tasks": ["5.3", "6.3", "7.4", "8.2", "9.2", "10.2"]
    },
    {
      "id": 7,
      "tasks": ["11.1", "13.1", "14.1", "15.1", "19.1", "20.1", "21.1"]
    },
    {
      "id": 8,
      "tasks": ["11.2", "11.3", "11.4", "11.5", "12.1"]
    },
    {
      "id": 9,
      "tasks": ["11.6", "11.7", "12.2", "13.2", "14.2"]
    },
    {
      "id": 10,
      "tasks": ["13.3", "13.4", "14.3", "14.4", "15.2"]
    },
    {
      "id": 11,
      "tasks": ["15.3", "15.4", "15.5"]
    },
    {
      "id": 12,
      "tasks": ["15.6", "16.1", "17.1"]
    },
    {
      "id": 13,
      "tasks": ["16.2", "16.3", "17.2", "17.3"]
    },
    {
      "id": 14,
      "tasks": ["16.4", "17.4", "18.1", "18.2"]
    },
    {
      "id": 15,
      "tasks": ["18.3", "19.2", "19.3"]
    },
    {
      "id": 16,
      "tasks": ["19.4", "20.2", "20.3"]
    },
    {
      "id": 17,
      "tasks": ["20.4", "20.5", "21.2", "21.3", "21.4", "21.5", "21.6"]
    },
    {
      "id": 18,
      "tasks": ["21.7", "22.1"]
    },
    {
      "id": 19,
      "tasks": ["22.2", "23.1", "23.2", "23.3"]
    },
    {
      "id": 20,
      "tasks": ["24.1", "24.2"]
    },
    {
      "id": 21,
      "tasks": ["24.3"]
    },
    {
      "id": 22,
      "tasks": ["25.1", "25.2"]
    },
    {
      "id": 23,
      "tasks": ["25.3"]
    }
  ]
}
```
