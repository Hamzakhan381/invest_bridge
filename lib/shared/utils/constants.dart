/// App-wide constants for the Investor-Entrepreneur Connector application
library;

// ============================================================================
// Max Length Constants
// ============================================================================

/// Maximum length for display names (user profiles, entrepreneur, investor)
const int maxDisplayNameLength = 100;

/// Maximum length for bio text
const int maxBioLength = 500;

/// Maximum length for description fields (proposals, etc.)
const int maxDescriptionLength = 2000;

/// Maximum length for messages in conversations and interest requests
const int maxMessageLength = 500;

/// Maximum length for professional background text
const int maxProfessionalBackgroundLength = 1000;

/// Maximum length for location text
const int maxLocationLength = 200;

/// Maximum length for URL fields (website, LinkedIn)
const int maxUrlLength = 500;

/// Maximum length for business name
const int maxBusinessNameLength = 200;

/// Maximum length for tagline
const int maxTaglineLength = 100;

/// Maximum length for proposal fields (problem, solution, target market, etc.)
const int maxProposalFieldLength = 1000;

/// Maximum length for full name during registration
const int maxFullNameLength = 100;

/// Maximum length for password
const int maxPasswordLength = 128;

/// Minimum length for password
const int minPasswordLength = 8;

// ============================================================================
// File Size Constants (in bytes)
// ============================================================================

/// Maximum size for profile images (5 MB)
const int maxImageSize = 5 * 1024 * 1024; // 5 MB in bytes

/// Maximum size for proposal images and documents (10 MB)
const int maxDocumentSize = 10 * 1024 * 1024; // 10 MB in bytes

/// Maximum number of supporting documents per proposal
const int maxSupportingDocuments = 5;

// ============================================================================
// Business Stage Values
// ============================================================================

/// Available business stage options for proposals
const List<String> businessStages = [
  'idea',
  'prototype',
  'mvp',
  'early_revenue',
  'growth',
];

/// Display labels for business stages
const Map<String, String> businessStageLabels = {
  'idea': 'Idea',
  'prototype': 'Prototype',
  'mvp': 'MVP',
  'early_revenue': 'Early Revenue',
  'growth': 'Growth',
};

// ============================================================================
// Investor Type Values
// ============================================================================

/// Available investor type options
const List<String> investorTypes = [
  'angel',
  'vc',
  'private_equity',
  'individual',
];

/// Display labels for investor types
const Map<String, String> investorTypeLabels = {
  'angel': 'Angel Investor',
  'vc': 'Venture Capital',
  'private_equity': 'Private Equity',
  'individual': 'Individual Investor',
};

// ============================================================================
// Industry Values
// ============================================================================

/// Available industry options for proposals and investor preferences
const List<String> industries = [
  'technology',
  'healthcare',
  'finance',
  'education',
  'retail',
  'manufacturing',
  'real_estate',
  'agriculture',
  'energy',
  'transportation',
  'hospitality',
  'entertainment',
  'telecommunications',
  'construction',
  'consulting',
  'other',
];

/// Display labels for industries
const Map<String, String> industryLabels = {
  'technology': 'Technology',
  'healthcare': 'Healthcare',
  'finance': 'Finance',
  'education': 'Education',
  'retail': 'Retail',
  'manufacturing': 'Manufacturing',
  'real_estate': 'Real Estate',
  'agriculture': 'Agriculture',
  'energy': 'Energy',
  'transportation': 'Transportation',
  'hospitality': 'Hospitality',
  'entertainment': 'Entertainment',
  'telecommunications': 'Telecommunications',
  'construction': 'Construction',
  'consulting': 'Consulting',
  'other': 'Other',
};

// ============================================================================
// Category Values
// ============================================================================

/// Available category options for proposals
const List<String> categories = [
  'saas',
  'ecommerce',
  'marketplace',
  'mobile_app',
  'hardware',
  'biotech',
  'fintech',
  'edtech',
  'cleantech',
  'consumer_goods',
  'b2b_services',
  'b2c_services',
  'social_impact',
  'other',
];

/// Display labels for categories
const Map<String, String> categoryLabels = {
  'saas': 'SaaS',
  'ecommerce': 'E-commerce',
  'marketplace': 'Marketplace',
  'mobile_app': 'Mobile App',
  'hardware': 'Hardware',
  'biotech': 'Biotech',
  'fintech': 'Fintech',
  'edtech': 'Edtech',
  'cleantech': 'Cleantech',
  'consumer_goods': 'Consumer Goods',
  'b2b_services': 'B2B Services',
  'b2c_services': 'B2C Services',
  'social_impact': 'Social Impact',
  'other': 'Other',
};

// ============================================================================
// Proposal Status Values
// ============================================================================

/// Available proposal status options
const List<String> proposalStatuses = [
  'draft',
  'published',
  'closed',
  'removed',
];

/// Display labels for proposal statuses
const Map<String, String> proposalStatusLabels = {
  'draft': 'Draft',
  'published': 'Published',
  'closed': 'Closed',
  'removed': 'Removed',
};

// ============================================================================
// Interest Request Status Values
// ============================================================================

/// Available interest request status options
const List<String> requestStatuses = [
  'pending',
  'accepted',
  'rejected',
  'withdrawn',
];

/// Display labels for interest request statuses
const Map<String, String> requestStatusLabels = {
  'pending': 'Pending',
  'accepted': 'Accepted',
  'rejected': 'Rejected',
  'withdrawn': 'Withdrawn',
};

// ============================================================================
// Account Status Values
// ============================================================================

/// Available account status options
const List<String> accountStatuses = [
  'active',
  'blocked',
];

/// Display labels for account statuses
const Map<String, String> accountStatusLabels = {
  'active': 'Active',
  'blocked': 'Blocked',
};

// ============================================================================
// User Role Values
// ============================================================================

/// Available user role options
const List<String> userRoles = [
  'entrepreneur',
  'investor',
  'admin',
];

/// Display labels for user roles
const Map<String, String> userRoleLabels = {
  'entrepreneur': 'Entrepreneur',
  'investor': 'Investor',
  'admin': 'Administrator',
};

// ============================================================================
// Currency Values
// ============================================================================

/// Available currency options
const List<String> currencies = [
  'USD',
  'EUR',
  'GBP',
  'JPY',
  'CNY',
  'INR',
  'AUD',
  'CAD',
  'CHF',
  'SEK',
  'NZD',
  'SGD',
  'HKD',
  'NOK',
  'KRW',
  'TRY',
  'RUB',
  'BRL',
  'ZAR',
  'MXN',
];

/// Display labels for currencies (symbol - code)
const Map<String, String> currencyLabels = {
  'USD': '\$ USD',
  'EUR': '€ EUR',
  'GBP': '£ GBP',
  'JPY': '¥ JPY',
  'CNY': '¥ CNY',
  'INR': '₹ INR',
  'AUD': 'A\$ AUD',
  'CAD': 'C\$ CAD',
  'CHF': 'CHF',
  'SEK': 'kr SEK',
  'NZD': 'NZ\$ NZD',
  'SGD': 'S\$ SGD',
  'HKD': 'HK\$ HKD',
  'NOK': 'kr NOK',
  'KRW': '₩ KRW',
  'TRY': '₺ TRY',
  'RUB': '₽ RUB',
  'BRL': 'R\$ BRL',
  'ZAR': 'R ZAR',
  'MXN': '\$ MXN',
};

// ============================================================================
// Route Paths
// ============================================================================

/// Root route
const String routeRoot = '/';

/// Splash screen route
const String routeSplash = '/splash';

/// Authentication routes
const String routeLogin = '/login';
const String routeRegister = '/register';
const String routeForgotPassword = '/forgot-password';

/// Onboarding route
const String routeOnboarding = '/onboarding';

/// Entrepreneur routes
const String routeEntrepreneurDashboard = '/entrepreneur/dashboard';
const String routeEntrepreneurProfile = '/entrepreneur/profile';
const String routeEntrepreneurProposals = '/entrepreneur/proposals';
const String routeEntrepreneurProposalCreate = '/entrepreneur/proposals/create';
const String routeEntrepreneurProposalEdit = '/entrepreneur/proposals/:id/edit';
const String routeEntrepreneurInterestRequests = '/entrepreneur/interest-requests';
const String routeEntrepreneurConversations = '/entrepreneur/conversations';
const String routeEntrepreneurConversationDetail = '/entrepreneur/conversations/:id';
const String routeEntrepreneurNotifications = '/entrepreneur/notifications';

/// Investor routes
const String routeInvestorDashboard = '/investor/dashboard';
const String routeInvestorProfile = '/investor/profile';
const String routeInvestorDiscover = '/investor/discover';
const String routeInvestorProposalDetail = '/investor/proposals/:id';
const String routeInvestorSentRequests = '/investor/sent-requests';
const String routeInvestorConversations = '/investor/conversations';
const String routeInvestorConversationDetail = '/investor/conversations/:id';
const String routeInvestorNotifications = '/investor/notifications';

/// Admin routes
const String routeAdminDashboard = '/admin/dashboard';
const String routeAdminUsers = '/admin/users';
const String routeAdminProposals = '/admin/proposals';
const String routeAdminReports = '/admin/reports';

// ============================================================================
// Notification Types
// ============================================================================

/// Available notification type options
const List<String> notificationTypes = [
  'interest_request',
  'request_accepted',
  'request_rejected',
  'new_message',
  'account_blocked',
  'proposal_removed',
  'report_resolved',
];

/// Display labels for notification types
const Map<String, String> notificationTypeLabels = {
  'interest_request': 'Interest Request',
  'request_accepted': 'Request Accepted',
  'request_rejected': 'Request Rejected',
  'new_message': 'New Message',
  'account_blocked': 'Account Blocked',
  'proposal_removed': 'Proposal Removed',
  'report_resolved': 'Report Resolved',
};

// ============================================================================
// Report Status Values
// ============================================================================

/// Available report status options
const List<String> reportStatuses = [
  'unresolved',
  'resolved',
  'dismissed',
];

/// Display labels for report statuses
const Map<String, String> reportStatusLabels = {
  'unresolved': 'Unresolved',
  'resolved': 'Resolved',
  'dismissed': 'Dismissed',
};

// ============================================================================
// Report Reason Values
// ============================================================================

/// Predefined report reason options
const List<String> reportReasons = [
  'spam',
  'inappropriate',
  'fraud',
  'misleading',
  'harassment',
  'other',
];

/// Display labels for report reasons
const Map<String, String> reportReasonLabels = {
  'spam': 'Spam or Solicitation',
  'inappropriate': 'Inappropriate Content',
  'fraud': 'Suspected Fraud / Scam',
  'misleading': 'Misleading Information',
  'harassment': 'Harassment or Abuse',
  'other': 'Other',
};

// ============================================================================
// Validation Constants
// ============================================================================

/// Maximum investment amount allowed
const double maxInvestmentAmount = 999999999.99;

/// Minimum investment amount allowed
const double minInvestmentAmount = 0.01;

/// Maximum number of preferred industries an investor can select
const int maxPreferredIndustries = 20;

/// Minimum number of preferred industries an investor must select
const int minPreferredIndustries = 1;

// ============================================================================
// Pagination and Limits
// ============================================================================

/// Number of proposals to load per page in discovery feed
const int proposalsPerPage = 20;

/// Number of recent activity events to display on entrepreneur dashboard
const int maxRecentActivityEvents = 20;

/// Number of recommended proposals on investor dashboard
const int maxRecommendedProposals = 10;

/// Maximum number of conversations to display initially
const int maxConversationsInitial = 50;

/// Maximum number of notifications to display initially
const int maxNotificationsInitial = 50;

// ============================================================================
// File Type Allowed
// ============================================================================

/// Allowed image file extensions
const List<String> allowedImageExtensions = [
  'jpg',
  'jpeg',
  'png',
  'webp',
];

/// Allowed document file extensions
const List<String> allowedDocumentExtensions = [
  'pdf',
  'docx',
];

/// Allowed image MIME types
const List<String> allowedImageMimeTypes = [
  'image/jpeg',
  'image/png',
  'image/webp',
];

/// Allowed document MIME types
const List<String> allowedDocumentMimeTypes = [
  'application/pdf',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
];

// ============================================================================
// Timing Constants
// ============================================================================

/// Minimum splash screen display duration (milliseconds).
/// Long enough for the intro sequence to finish before routing.
const int minSplashDuration = 2200;

/// Maximum splash screen display duration (milliseconds)
const int maxSplashDuration = 5000;

/// Search input debounce duration (milliseconds)
const int searchDebounceMs = 300;

/// Network timeout duration for dashboard data loading (seconds)
const int dashboardLoadTimeout = 3;

// ============================================================================
// Error Messages
// ============================================================================

/// Generic error message
const String errorGeneric = 'An error occurred. Please try again.';

/// Network error message
const String errorNetwork = 'Network error. Please check your connection.';

/// Permission denied error message
const String errorPermissionDenied = 'You do not have permission to perform this action.';

/// Account blocked error message
const String errorAccountBlocked = 'Your account has been suspended. Please contact support.';

/// Email already exists error message
const String errorEmailExists = 'An account with this email already exists.';

/// Invalid credentials error message
const String errorInvalidCredentials = 'Invalid email or password.';

/// Password reset email sent confirmation
const String msgPasswordResetSent = 'Password reset email sent. Please check your inbox.';

/// Password reset failed error message
const String errorPasswordResetFailed = 'Failed to send reset email. Please try again.';

/// Logout failed error message
const String errorLogoutFailed = 'Logout failed. Please try again.';

/// Profile update success message
const String msgProfileUpdated = 'Profile updated successfully';

/// Proposal saved success message
const String msgProposalSaved = 'Proposal saved successfully';

/// Proposal deleted success message
const String msgProposalDeleted = 'Proposal deleted';

/// Delete proposal failed error message
const String errorDeleteProposalFailed = 'Failed to delete proposal. Please try again.';

/// Duplicate interest request error message
const String errorDuplicateRequest = 'You already have a pending request for this proposal.';

/// Proposal closed message
const String msgProposalClosed = 'This proposal is closed';
