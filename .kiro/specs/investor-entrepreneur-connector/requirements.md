# Requirements Document

## Introduction

The Investor-Entrepreneur Connector is a cross-platform mobile application (Android primary, iOS supported) built with Flutter and Firebase. It serves as a connection platform where entrepreneurs publish business proposals seeking investment, investors discover and express interest in those proposals, and administrators moderate the platform content. The app does not facilitate actual money transfers, provide financial advice, or guarantee investment outcomes — it is a discovery and communication bridge only.

The application targets three distinct user roles: Entrepreneur, Investor, and Administrator. Each role has a dedicated interface and permissions enforced via Firebase Authentication custom claims and Firestore security rules.

## Glossary

- **App**: The Investor-Entrepreneur Connector mobile application
- **Entrepreneur**: A registered user who creates and manages business proposals
- **Investor**: A registered user who browses proposals and sends interest requests
- **Administrator**: A privileged user who moderates users, proposals, and reports; role is assigned exclusively via Firebase custom claims
- **Proposal**: A business opportunity document created by an Entrepreneur, containing funding requirements, business description, and supporting media
- **Interest_Request**: A formal expression of interest sent by an Investor to an Entrepreneur for a specific Proposal
- **Conversation**: A real-time chat thread between an Entrepreneur and an Investor, created after an Interest_Request is accepted
- **Message**: A single text entry within a Conversation
- **Notification**: An in-app record of a system event (new interest, accepted/rejected request, new message) stored in Firestore
- **Report**: A user-submitted complaint about a Proposal or another user, reviewed by the Administrator
- **Auth_Service**: The Firebase Authentication service layer within the App
- **Firestore**: Cloud Firestore database used for persistent data storage
- **Storage**: Firebase Storage service used for file and image uploads
- **FCM**: Firebase Cloud Messaging service used for push notifications
- **Router**: The GoRouter-based navigation service within the App
- **Validator**: The form validation utility within the App
- **Business_Stage**: The maturity classification of a Proposal: Idea, Prototype, MVP, Early Revenue, or Growth
- **Proposal_Status**: The publication state of a Proposal: Draft, Published, or Closed
- **Request_Status**: The lifecycle state of an Interest_Request: Pending, Accepted, Rejected, or Withdrawn

---

## Requirements

### Requirement 1: User Registration

**User Story:** As a new user, I want to register an account with my name, email, password, and role, so that I can access the platform as either an Entrepreneur or Investor.

#### Acceptance Criteria

1. THE App SHALL provide a registration screen with fields for Full Name, Email, Password, Confirm Password, and Role selection (Entrepreneur or Investor).
2. WHEN a user submits the registration form, THE Validator SHALL verify that Full Name is between 1 and 100 characters, Email contains exactly one `@` symbol with at least one `.` in the domain portion and no whitespace, Password is between 8 and 128 characters, Confirm Password matches Password exactly, and a Role is selected.
3. IF any registration field fails validation, THEN THE App SHALL display an inline error message adjacent to the failing field without submitting the form.
4. WHEN all fields are valid and the user submits, THE Auth_Service SHALL create a Firebase Authentication account and store the user's Full Name, Email, Role, account status (active), and creation timestamp in the Firestore `users` collection.
5. THE Auth_Service SHALL never store the user's password in Firestore or any database collection.
6. WHEN registration succeeds, THE Router SHALL navigate the user to the profile-creation screen if the selected Role is Entrepreneur, or to the onboarding screen if the selected Role is Investor.
7. IF the Firestore write fails after the Firebase Authentication account has been created, THEN THE Auth_Service SHALL delete the newly created Firebase Authentication account and THE App SHALL display an error message indicating that registration could not be completed, leaving no partial user record.
8. IF the email address is already registered, THEN THE App SHALL display the message "An account with this email already exists."
9. IF the Firebase Authentication service returns an error during registration, THEN THE App SHALL display a user-readable error message without exposing raw error codes or stack traces.

---

### Requirement 2: User Login

**User Story:** As a registered user, I want to log in with my email and password, so that I can access my role-specific dashboard.

#### Acceptance Criteria

1. THE App SHALL provide a login screen with fields for Email and Password, a show/hide password toggle, and a "Forgot Password" link.
2. WHEN a user submits the login form, THE Validator SHALL verify that Email contains exactly one `@` symbol with at least one `.` in the domain portion and no whitespace, and that Password is between 1 and 128 characters.
3. IF a login field is empty on submit, THEN THE App SHALL display an inline error message for each empty field.
4. IF credentials are valid and the account status is active and profile setup is marked complete in Firestore, THEN THE Auth_Service SHALL authenticate the user and THE Router SHALL navigate to the role-appropriate dashboard (Entrepreneur Dashboard, Investor Dashboard, or Admin Dashboard).
5. IF credentials are valid and the account status is active and profile setup is not yet marked complete in Firestore, THEN THE Router SHALL navigate the user to the profile creation screen for their role.
6. IF the email or password is incorrect, THEN THE App SHALL display the message "Invalid email or password."
7. IF the user's account status is blocked, THEN THE App SHALL display the message "Your account has been suspended. Please contact support." and prevent navigation to any dashboard.

---

### Requirement 3: Password Reset

**User Story:** As a user who has forgotten my password, I want to request a password reset email, so that I can regain access to my account.

#### Acceptance Criteria

1. THE App SHALL provide a Forgot Password screen with an Email input field and a submit button.
2. IF the Email field is empty or does not contain exactly one `@` with at least one `.` in the domain portion when the user submits, THEN THE App SHALL display an inline error "Please enter a valid email address." without contacting Firebase.
3. WHEN the user submits the Forgot Password form with a validly formatted email, THE Auth_Service SHALL send a password reset email via Firebase Authentication.
4. WHEN the reset email is dispatched, THE App SHALL display the confirmation message "Password reset email sent. Please check your inbox."
5. IF the submitted email is not registered, THE App SHALL still display the same confirmation message to prevent email enumeration.
6. IF the Firebase Authentication service returns an error during the reset request, THEN THE App SHALL display the message "Failed to send reset email. Please try again."

---

### Requirement 4: Logout

**User Story:** As an authenticated user, I want to log out of my account, so that my session is ended securely.

#### Acceptance Criteria

1. THE App SHALL provide a logout option accessible from the main navigation menu of every role-specific dashboard.
2. WHEN the user taps the logout option, THE App SHALL display a confirmation dialog before proceeding.
3. WHEN the user confirms logout, THE Auth_Service SHALL sign out the user from Firebase Authentication, clear all locally cached session data, and THE Router SHALL navigate to the Login screen.
4. IF the Firebase Authentication sign-out call fails, THEN THE App SHALL display the message "Logout failed. Please try again."

---

### Requirement 5: Splash Screen and Auth State Routing

**User Story:** As a user opening the app, I want to be routed directly to my dashboard if already logged in, so that I do not have to log in on every launch.

#### Acceptance Criteria

1. THE App SHALL display a splash screen with the application logo for a minimum of 1 second and a maximum of 5 seconds while checking authentication state.
2. WHEN authentication state has been determined and an authenticated session is detected, THE Router SHALL navigate the user to the role-appropriate dashboard based on their Firestore role and account status.
3. WHEN authentication state has been determined and no authenticated session is detected, THE Router SHALL navigate the user to the Login screen.
4. IF an authenticated user's account status is blocked, THEN THE Router SHALL navigate to the Login screen and display the message "Your account has been suspended."
5. IF an authenticated user has not completed their role profile, THEN THE Router SHALL navigate to the profile creation screen before showing the dashboard.
6. IF the Firestore read of the authenticated user's profile fails during splash, THEN THE App SHALL display an error message and provide a retry option without navigating to any dashboard.

---

### Requirement 6: Onboarding Screens

**User Story:** As a first-time user, I want to see onboarding screens that explain the app's value, so that I understand how to use the platform before creating my profile.

#### Acceptance Criteria

1. THE App SHALL display three sequential onboarding screens after first-time Investor registration, with titles and descriptions: "Discover" (find investment opportunities), "Connect" (send and receive interest requests), and "Grow" (build relationships through messaging).
2. THE App SHALL display a visible "Next" button to advance through onboarding screens one at a time and a visible "Skip" button to navigate directly to profile setup from any onboarding screen.
3. WHEN the user taps "Next" on the third onboarding screen or taps "Skip" on any screen, THE Router SHALL navigate to the Investor profile creation screen.
4. WHEN the user has previously completed or skipped onboarding, THE App SHALL not display onboarding screens on subsequent app launches, using a persisted flag to record completion.

---

### Requirement 7: Entrepreneur Profile Management

**User Story:** As an Entrepreneur, I want to create and edit my professional profile, so that investors can evaluate my background before engaging with my proposals.

#### Acceptance Criteria

1. THE App SHALL provide an Entrepreneur profile form with fields for Display Name (max 100 characters), Profile Photo, Bio (max 500 characters), Professional Background (max 1000 characters), Location (max 200 characters), Website URL (max 500 characters, optional), and LinkedIn URL (max 500 characters, optional).
2. WHEN an Entrepreneur submits the profile form, THE Validator SHALL verify that Display Name is non-empty and Bio does not exceed 500 characters.
3. WHERE Website URL or LinkedIn URL is provided, THE Validator SHALL verify the value begins with `https://` before allowing submission.
4. IF a required Entrepreneur profile field fails validation, THEN THE App SHALL display an inline error message for that field.
5. WHEN the profile form is valid and submitted, THE App SHALL save the profile data to the Firestore `entrepreneurProfiles` collection under the authenticated user's UID.
6. WHERE a Profile Photo is provided, THE App SHALL accept only JPEG, PNG, or WebP files of no more than 5 MB, upload the image to Firebase Storage, and store the resulting download URL in the profile document.
7. WHEN an Entrepreneur updates an existing profile, THE App SHALL overwrite the existing Firestore document and display a "Profile updated successfully" confirmation.
8. WHEN an Investor views an Entrepreneur's public profile page, THE App SHALL display the Entrepreneur's Display Name, Profile Photo, Bio, and Location.
9. IF the Firestore save operation fails, THEN THE App SHALL display an error message and preserve the user's entered data so they may retry without re-entering information.

---

### Requirement 8: Investor Profile Management

**User Story:** As an Investor, I want to create and edit my investor profile, so that entrepreneurs can understand my investment preferences and background.

#### Acceptance Criteria

1. THE App SHALL provide an Investor profile form with fields for Display Name (max 100 characters), Profile Photo, Bio (max 500 characters), Investor Type (Angel, Venture Capital, Private Equity, Individual), Preferred Industries (multi-select, 1 to 20 selections), Minimum Investment Amount (greater than 0, up to 999,999,999.99), Maximum Investment Amount (greater than or equal to Minimum, up to 999,999,999.99), and Currency.
2. WHEN an Investor submits the profile form, THE Validator SHALL verify that Display Name is non-empty, Minimum Investment Amount is greater than 0, Maximum Investment Amount is greater than or equal to Minimum Investment Amount, and at least one Preferred Industry is selected.
3. IF a required Investor profile field fails validation, THEN THE App SHALL display an inline error message for that field.
4. WHEN the profile form is valid and submitted, THE App SHALL save the profile data to the Firestore `investorProfiles` collection under the authenticated user's UID.
5. WHERE a Profile Photo is provided, THE App SHALL accept only JPEG, PNG, or WebP files of no more than 5 MB, upload the image to Firebase Storage, and store the resulting download URL in the profile document.
6. WHEN an Investor updates an existing profile, THE App SHALL overwrite the existing Firestore document and display a "Profile updated successfully" confirmation.
7. WHEN an Entrepreneur views an Investor's public profile page, THE App SHALL display the Investor's Display Name, Profile Photo, Bio, Investor Type, and Preferred Industries.
8. IF the Firestore save operation fails, THEN THE App SHALL display an error message and preserve the user's entered data so they may retry without re-entering information.

---

### Requirement 9: Proposal Creation and Editing

**User Story:** As an Entrepreneur, I want to create and edit business proposals, so that I can present my business opportunity to potential investors.

#### Acceptance Criteria

1. THE App SHALL provide a proposal form with fields for Business Name (max 200 characters), Tagline (max 100 characters), Industry, Category, Description (max 2000 characters), Problem Statement (max 1000 characters), Solution (max 1000 characters), Target Market (max 1000 characters), Business Model (max 1000 characters), Funding Required (greater than 0, up to 999,999,999.99), Currency, Business Stage (Idea / Prototype / MVP / Early Revenue / Growth), Use of Funds (max 1000 characters), and Proposal Status (Draft / Published).
2. WHEN an Entrepreneur submits the proposal form, THE Validator SHALL verify that Business Name, Industry, Category, Description, Funding Required, Currency, Business Stage, and Proposal Status are all provided, and that Funding Required is greater than 0.
3. IF a required proposal field fails validation, THEN THE App SHALL display an inline error message for each failing field.
4. WHERE a Business Logo or Proposal Image is provided, THE App SHALL accept only JPEG, PNG, or WebP files of no more than 10 MB, upload the file to Firebase Storage, and store the download URL in the proposal document.
5. WHERE supporting documents (PDF, DOCX) are attached, THE App SHALL upload each file to Firebase Storage, store each download URL in the proposal document, enforce a maximum file size of 10 MB per document, and limit the total number of supporting documents to 5 per proposal.
6. WHEN a valid proposal form is submitted, THE App SHALL save the proposal to the Firestore `proposals` collection with the Entrepreneur's UID, creation timestamp, and all form data.
7. WHEN an Entrepreneur edits an existing proposal, THE App SHALL update the Firestore document and display a "Proposal saved successfully" confirmation.
8. WHEN an Entrepreneur sets a proposal status to Published, THE App SHALL make the proposal visible in the Investor discovery feed.
9. WHEN an Entrepreneur sets a proposal status to Draft, THE App SHALL hide the proposal from the Investor discovery feed.
10. WHEN an Entrepreneur sets a proposal status to Closed, THE App SHALL hide the proposal from the discovery feed and prevent new Interest_Requests from being submitted against it.
11. IF the Firestore or Storage save operation fails, THEN THE App SHALL display an error message and preserve the user's entered data so they may retry without re-entering information.

---

### Requirement 10: Proposal Deletion

**User Story:** As an Entrepreneur, I want to delete a proposal, so that I can remove opportunities that are no longer relevant.

#### Acceptance Criteria

1. THE App SHALL provide a delete option on each proposal accessible only to the owning Entrepreneur.
2. WHEN an Entrepreneur initiates proposal deletion, THE App SHALL display a confirmation dialog before proceeding.
3. WHEN deletion is confirmed, THE App SHALL remove the proposal document from Firestore, delete all associated files from Firebase Storage, and cancel all Pending Interest_Requests linked to the proposal.
4. WHEN deletion succeeds, THE App SHALL display a "Proposal deleted" confirmation and remove the proposal from the Entrepreneur's dashboard list.
5. IF the Firestore or Storage delete operation fails, THEN THE App SHALL display the message "Failed to delete proposal. Please try again." and leave the proposal in its pre-deletion state.

---

### Requirement 11: Entrepreneur Dashboard

**User Story:** As an Entrepreneur, I want a dashboard that summarizes my activity, so that I can monitor my proposals and incoming investor interest at a glance.

#### Acceptance Criteria

1. THE App SHALL display an Entrepreneur dashboard showing: total number of proposals grouped by status (Draft, Published, Closed), number of pending Interest_Requests, and a list of up to 20 recent activity events (new interest requests, accepted conversations) ordered by descending timestamp.
2. WHEN the Entrepreneur dashboard loads, THE App SHALL retrieve summary data from Firestore using queries scoped to the authenticated Entrepreneur's UID and display a loading indicator until all data is returned, completing within 3 seconds under normal network conditions.
3. IF the Firestore retrieval fails during dashboard load, THEN THE App SHALL display an error message and provide a retry option.
4. THE App SHALL provide navigation from the dashboard to the Proposal list, Interest_Request list, Conversation list, Notification list, and Profile screen.
5. WHEN new Interest_Requests arrive while the Entrepreneur is on the dashboard, THE App SHALL update the pending request count in real time via a Firestore stream listener.

---

### Requirement 12: Entrepreneur Interest Request Management

**User Story:** As an Entrepreneur, I want to review and respond to investor interest requests, so that I can decide which investors to engage with.

#### Acceptance Criteria

1. THE App SHALL display a list of all Interest_Requests for the authenticated Entrepreneur's proposals, ordered by submission timestamp descending, showing Investor name, Investor profile photo, Proposal name, request message, and Request_Status; WHEN the list is empty, THE App SHALL display the message "No interest requests yet."
2. WHEN an Entrepreneur views a Pending Interest_Request, THE App SHALL provide Accept and Reject action buttons.
3. WHEN an Entrepreneur accepts an Interest_Request, THE App SHALL update the Request_Status to Accepted in Firestore.
4. WHEN an Entrepreneur accepts an Interest_Request and no Conversation between the Entrepreneur and Investor for that Proposal already exists, THE App SHALL create a new Conversation document in the `conversations` collection between the Entrepreneur and the Investor.
5. WHEN an Entrepreneur accepts an Interest_Request, THE App SHALL send a notification to the Investor.
6. WHEN an Entrepreneur rejects an Interest_Request, THE App SHALL update the Request_Status to Rejected in Firestore and send a notification to the Investor.
7. WHEN an Interest_Request has already been Accepted or Rejected, THE App SHALL display the status label instead of action buttons.
8. IF the Firestore write for Accept or Reject fails, THEN THE App SHALL display an error message and leave the Request_Status unchanged.

---

### Requirement 13: Investor Dashboard

**User Story:** As an Investor, I want a dashboard that shows recommended proposals and my activity, so that I can quickly access relevant opportunities.

#### Acceptance Criteria

1. THE App SHALL display an Investor dashboard showing: a list of up to 10 recommended proposals (most recently published), a count of sent Interest_Requests grouped by status (Pending, Accepted, Rejected), and a list of active Conversations in which the authenticated Investor is a participant.
2. WHEN the Investor dashboard loads, THE App SHALL retrieve published proposals ordered by creation timestamp descending, scoped to a maximum of 10 items for the recommendations list.
3. THE App SHALL provide navigation from the dashboard to the Proposal discovery feed, Sent Request list, Conversation list, Notification list, and Profile screen.
4. WHEN a sent Interest_Request status changes, THE App SHALL update the status count in real time via a Firestore stream listener.
5. WHEN the Conversation list changes, THE App SHALL update the active conversation list in real time via a Firestore stream listener.
6. IF the Firestore retrieval fails during dashboard load, THEN THE App SHALL display an error message and provide a retry option.

---

### Requirement 14: Proposal Discovery and Filtering

**User Story:** As an Investor, I want to browse and filter published proposals, so that I can find opportunities that match my investment criteria.

#### Acceptance Criteria

1. THE App SHALL display a discovery feed of all Proposals with Proposal_Status of Published, showing Business Name, Tagline, Industry, Funding Required, Currency, Business Stage, and Business Logo, loading 20 proposals per page with a load-more control.
2. WHEN the user enters text in the search bar on the discovery feed, THE App SHALL filter the displayed proposals to those whose Business Name or Tagline contains the entered text, updating the results within 300 milliseconds of the user stopping input.
3. THE App SHALL provide filter controls for Industry, Category, Business Stage, and Funding Range (minimum amount ≥ 0 and maximum amount ≤ 999,999,999).
4. WHEN the user applies one or more filters or enters search text, THE App SHALL update the discovery feed to show only proposals matching all applied filters and the search text simultaneously.
5. WHEN the discovery feed has no results matching the applied filters or search text, THE App SHALL display the message "No proposals match your criteria."
6. WHEN an Investor taps a proposal in the discovery feed, THE App SHALL navigate to the Proposal Detail screen for that proposal.

---

### Requirement 15: Proposal Detail View

**User Story:** As an Investor, I want to view the full details of a proposal, so that I can evaluate the business opportunity before expressing interest.

#### Acceptance Criteria

1. THE App SHALL display a Proposal Detail screen showing all proposal fields: Business Name, Tagline, Industry, Category, Description, Problem Statement, Solution, Target Market, Business Model, Funding Required, Currency, Business Stage, Use of Funds, Business Logo, and any uploaded images.
2. THE App SHALL display the Entrepreneur's Display Name and Profile Photo on the Proposal Detail screen with a link to the Entrepreneur's public profile.
3. WHERE supporting documents are attached to the proposal, THE App SHALL list document names and provide an action to open each document for inline viewing or downloading.
4. WHEN an Investor views a Proposal Detail screen for a proposal to which they have no Pending, Accepted, or Rejected Interest_Request, THE App SHALL display an enabled "Send Interest" button.
5. IF an Investor already has a Pending Interest_Request for the proposal, THEN THE App SHALL display the button label "Request Pending" and disable the button.
6. IF an Investor already has an Accepted Interest_Request for the proposal, THEN THE App SHALL display the button label "Connected" and disable the button.
7. IF an Investor already has a Rejected Interest_Request for the proposal, THEN THE App SHALL display the button label "Request Rejected" and disable the button.
8. IF the Proposal_Status is Closed or Removed, THEN THE App SHALL display "This proposal is closed" and hide the "Send Interest" button.
9. IF the Proposal Detail screen fails to load, THEN THE App SHALL display an error message and provide a retry option.

---

### Requirement 16: Send Interest Request

**User Story:** As an Investor, I want to send a personalized interest request to an Entrepreneur, so that I can introduce myself and express my investment intent.

#### Acceptance Criteria

1. WHEN an Investor taps "Send Interest" on a Proposal Detail screen, THE App SHALL display a dialog with a text field for a personalized message (max 500 characters).
2. WHEN the Investor submits the interest dialog, THE App SHALL verify that the message field contains at least 1 non-whitespace character before proceeding.
3. IF the message field is empty or contains only whitespace on submit, THEN THE App SHALL display the inline error "Please enter a message."
4. WHEN the message is valid and submitted, THE App SHALL create an Interest_Request document in the Firestore `interestRequests` collection with Investor UID, Entrepreneur UID, Proposal ID, message, Request_Status of Pending, and submission timestamp.
5. WHEN the Interest_Request is successfully created, THE App SHALL attempt to send a Notification to the Entrepreneur; IF the notification creation fails, THE App SHALL log the failure but NOT reverse the successfully created Interest_Request.
6. IF an Investor attempts to submit an Interest_Request for a proposal where a Pending request already exists, THEN THE App SHALL display the message "You already have a pending request for this proposal."
7. IF the Firestore write for the Interest_Request fails, THEN THE App SHALL display an error message and retain the message text in the dialog so the user may retry without re-entering it.

---

### Requirement 17: Investor Sent Request Management

**User Story:** As an Investor, I want to view all my sent interest requests and their statuses, so that I can track my engagement with proposals.

#### Acceptance Criteria

1. THE App SHALL display a list of all Interest_Requests submitted by the authenticated Investor, ordered by submission timestamp descending, showing Proposal name, Entrepreneur name, submission timestamp, and Request_Status; WHEN the list is empty, THE App SHALL display the message "You have not sent any interest requests yet."
2. WHEN an Interest_Request has Request_Status of Pending, THE App SHALL provide a "Withdraw" action button.
3. WHEN an Investor taps "Withdraw", THE App SHALL display a confirmation dialog before proceeding.
4. WHEN withdrawal is confirmed, THE App SHALL update the Request_Status to Withdrawn in Firestore and remove the "Withdraw" button.
5. IF the Firestore write for withdrawal fails, THEN THE App SHALL display an error message and leave the Request_Status as Pending.
6. WHEN the Entrepreneur accepts or rejects a request, THE App SHALL update the displayed Request_Status in real time.

---

### Requirement 18: Messaging — Conversation List

**User Story:** As an authenticated user (Entrepreneur or Investor), I want to view all my active conversations, so that I can continue discussions with my connections.

#### Acceptance Criteria

1. THE App SHALL display a Conversation list showing, for each Conversation: the other participant's Display Name, Profile Photo, the last Message text truncated to 60 characters, the last Message timestamp, and a numeric unread message count badge when unread messages exist.
2. WHEN the Conversation list loads, THE App SHALL retrieve only Conversations where the authenticated user's UID is listed as a participant.
3. THE App SHALL sort the Conversation list by last message timestamp in descending order.
4. THE App SHALL update the Conversation list in real time via a Firestore stream listener.
5. WHEN the user taps a Conversation, THE Router SHALL navigate to the Chat screen for that Conversation.
6. WHEN no Conversations exist for the authenticated user, THE App SHALL display the message "No conversations yet."

---

### Requirement 19: Messaging — Real-Time Chat

**User Story:** As a conversation participant, I want to send and receive messages in real time, so that I can communicate directly with the other party.

#### Acceptance Criteria

1. THE App SHALL display a Chat screen showing all Messages in the Conversation as chat bubbles, with the authenticated user's messages right-aligned and the other participant's messages left-aligned.
2. WHEN the Chat screen loads, THE App SHALL retrieve messages from the `messages` subcollection of the Conversation document, ordered by timestamp ascending.
3. THE App SHALL update the Chat screen in real time via a Firestore stream listener on the messages subcollection.
4. WHEN new messages arrive, THE App SHALL automatically scroll to the most recent message.
5. THE App SHALL provide a text input field (max 500 characters) and a send button for composing messages.
6. WHEN a user submits a non-empty message, THE App SHALL add a Message document to the Conversation's `messages` subcollection with sender UID, text, timestamp, and a read status of false for the recipient.
7. WHEN the Chat screen is open, THE App SHALL mark all unread messages in the Conversation as read in Firestore.
8. IF a non-participant user attempts to access a Conversation, THEN THE App SHALL deny access and THE Router SHALL navigate to the previous screen.
9. IF the Firestore write for a sent message fails, THEN THE App SHALL display an error message and retain the message text in the input field so the user may retry.
10. IF the message input field is empty and the user taps send, THEN THE App SHALL take no action.

---

### Requirement 20: In-App Notifications

**User Story:** As a user, I want to receive in-app notifications about activity relevant to me, so that I stay informed about new requests, messages, and proposal updates.

#### Acceptance Criteria

1. WHEN a new Interest_Request is received by an Entrepreneur, THE App SHALL create a Notification document in the Firestore `notifications` collection for that Entrepreneur.
2. WHEN an Interest_Request is accepted by an Entrepreneur, THE App SHALL create a Notification document in the Firestore `notifications` collection for the Investor.
3. WHEN an Interest_Request is rejected by an Entrepreneur, THE App SHALL create a Notification document in the Firestore `notifications` collection for the Investor.
4. WHEN a new Message is received in a Conversation, THE App SHALL create a Notification document in the Firestore `notifications` collection for the recipient.
5. THE App SHALL display a Notification list screen showing all Notifications for the authenticated user, ordered by timestamp descending, with unread Notifications displayed with a distinct background color different from read Notifications.
6. WHEN a user taps a Notification whose related content still exists, THE App SHALL mark it as read in Firestore and navigate to the relevant screen.
7. WHEN a user taps a Notification whose related content has been deleted, THE App SHALL mark it as read in Firestore and display a message indicating the content is no longer available.
8. THE App SHALL display a numeric badge on the Notification navigation item when unread Notifications exist.
9. WHEN the unread Notification count changes, THE App SHALL update the badge count in real time.
10. THE App SHALL provide a "Mark all as read" action on the Notification list screen.
11. WHEN the Notification list is empty, THE App SHALL display the message "No notifications yet."

---

### Requirement 21: Push Notifications via FCM

**User Story:** As a user, I want to receive push notifications on my device, so that I am alerted to new activity even when the app is in the background.

#### Acceptance Criteria

1. WHEN a user launches the App for the first time after authentication, THE App SHALL request push notification permission from the user.
2. WHEN a user grants push notification permission, THE App SHALL retrieve the FCM device token and store it in the user's Firestore document.
3. WHEN the FCM device token is refreshed, THE App SHALL update the stored token in the user's Firestore document.
4. IF the user denies push notification permission, THE App SHALL not retry the permission request in the same session and SHALL continue operating without push notifications.
5. WHEN a Notification is created for a user, THE App SHALL trigger an FCM push notification to the recipient's registered device token containing the notification title and body.
6. WHEN the user taps a push notification while the app is in the background or terminated, THE App SHALL open and navigate to the relevant screen associated with the notification payload.
7. IF FCM delivery fails for a registered token, THE App SHALL log the failure and fall back to the in-app Notification system only.
8. WHERE FCM credentials are unavailable during development, THE App SHALL log the notification payload to the console and display the notification as an in-app local notification instead.

---

### Requirement 22: Admin Dashboard

**User Story:** As an Administrator, I want a dashboard showing platform statistics, so that I can monitor the health and activity of the platform.

#### Acceptance Criteria

1. THE App SHALL display an Admin dashboard accessible only to users whose Firebase custom claims include the Administrator role.
2. IF a non-Administrator user attempts to access the Admin dashboard, THEN THE Router SHALL redirect to the user's role-appropriate dashboard.
3. THE App SHALL display on the Admin dashboard: total registered users, total published proposals, and total unresolved Reports.
4. WHEN the Admin dashboard loads, THE App SHALL retrieve aggregate counts from Firestore using server-side queries scoped to the Administrator role and display a loading indicator until all counts are returned.
5. IF the Firestore retrieval of aggregate counts fails, THEN THE App SHALL display an error message indicating the counts could not be loaded and provide a retry action.
6. THE App SHALL provide navigation from the Admin dashboard to User Management, Proposal Moderation, and Report Management screens.

---

### Requirement 23: Admin User Management

**User Story:** As an Administrator, I want to view, search, and block or unblock users, so that I can enforce platform policies.

#### Acceptance Criteria

1. THE App SHALL display a User Management screen listing all registered users with Display Name, Email, Role, and account status (Active / Blocked).
2. WHEN an Administrator enters one or more characters in the search bar on the User Management screen, THE App SHALL filter the displayed user list to records whose Display Name or Email contains the entered text.
3. WHEN an Administrator taps a user record, THE App SHALL display the user's Display Name, Email, Role, account status, and registration timestamp, and provide Block and Unblock action buttons appropriate to the current status.
4. WHEN an Administrator blocks a user, THE App SHALL update the user's account status to Blocked in Firestore and display a "User blocked" confirmation.
5. WHEN an Administrator unblocks a user, THE App SHALL update the user's account status to Active in Firestore and display a "User unblocked" confirmation.
6. IF the Firestore update for a block or unblock action fails, THEN THE App SHALL display an error message indicating the action could not be completed and leave the user's account status unchanged.
7. THE Administrator role SHALL never be assignable by any user through the App's UI; it is set exclusively via Firebase Admin SDK or Cloud Functions.

---

### Requirement 24: Admin Proposal Moderation

**User Story:** As an Administrator, I want to review and remove inappropriate proposals, so that the platform content remains safe and relevant.

#### Acceptance Criteria

1. THE App SHALL display a Proposal Moderation screen listing all proposals with Business Name, Entrepreneur name, Proposal_Status, and creation timestamp.
2. WHEN an Administrator enters one or more characters in the search bar on the Proposal Moderation screen, THE App SHALL filter the displayed proposal list to records whose Business Name or Entrepreneur name contains the entered text.
3. WHEN an Administrator taps a proposal, THE App SHALL display the full Proposal Detail view with an administrative "Remove Proposal" action.
4. WHEN an Administrator taps "Remove Proposal", THE App SHALL display a confirmation dialog requiring explicit confirmation before proceeding.
5. WHEN an Administrator confirms removal of a proposal, THE App SHALL set the proposal's status to Removed in Firestore, making it invisible to Investors and Entrepreneurs in all non-admin views, and display a "Proposal removed" confirmation.
6. IF the Firestore update for proposal removal fails, THEN THE App SHALL display the message "Failed to remove proposal. Please try again."

---

### Requirement 25: Admin Report Management

**User Story:** As an Administrator, I want to review user-submitted reports, so that I can take appropriate action on flagged content or users.

#### Acceptance Criteria

1. THE App SHALL display a Report Management screen listing all Reports with reporter Display Name, report subject (Display Name for user reports or Business Name for proposal reports), report reason, submission timestamp, and resolution status (Unresolved / Resolved / Dismissed).
2. WHEN an Administrator taps a report, THE App SHALL display the full report details and provide "Resolve" and "Dismiss" action buttons.
3. WHEN an Administrator resolves a Report, THE App SHALL update the Report's status to Resolved in Firestore and display a "Report resolved" confirmation.
4. WHEN an Administrator dismisses a Report, THE App SHALL update the Report's status to Dismissed in Firestore and display a "Report dismissed" confirmation.
5. IF the Firestore update for a resolve or dismiss action fails, THEN THE App SHALL display an error message indicating the action could not be completed and leave the Report's status unchanged.
6. THE App SHALL allow any authenticated user to submit a Report against a Proposal or another user by selecting a reason from a predefined list of up to 10 options and providing an optional description of no more than 1000 characters.

---

### Requirement 26: Firestore Security Rules

**User Story:** As a platform operator, I want Firestore security rules that enforce ownership and role-based access, so that users can only read and write data they are authorized to access.

#### Acceptance Criteria

1. THE App's Firestore security rules SHALL allow a user to read and write their own document in the `users` collection, allow other authenticated users to read any user document, and deny write access to any document by any user other than its owner.
2. THE App's Firestore security rules SHALL allow authenticated users to read published Proposals and allow only the owning Entrepreneur to create, update, or delete a proposal document.
3. THE App's Firestore security rules SHALL allow only the Investor who created an Interest_Request to create it, allow the owning Entrepreneur to update only the Request_Status field of that document, and deny all other write access to Interest_Request documents.
4. THE App's Firestore security rules SHALL restrict Conversation and Message read/write access to the two UIDs listed as participants in the Conversation document.
5. THE App's Firestore security rules SHALL allow Notification read and update (mark as read) only by the Notification's recipient UID.
6. THE App's Firestore security rules SHALL allow write access to the `reports` collection by any authenticated user and restrict read and update access to users with Administrator custom claims.
7. THE App's Firestore security rules SHALL deny all unauthenticated access to every collection.
8. THE App's Firestore security rules SHALL allow users with Administrator custom claims to read and write documents in all collections.

---

### Requirement 27: Firebase Storage Security Rules

**User Story:** As a platform operator, I want Storage security rules that enforce file ownership, so that users cannot overwrite or delete files they do not own.

#### Acceptance Criteria

1. THE App's Storage security rules SHALL allow a user to upload, overwrite, and delete files only within a Storage path prefixed with their own UID.
2. THE App's Storage security rules SHALL allow any authenticated user to read uploaded proposal images and profile photos.
3. THE App's Storage security rules SHALL deny all unauthenticated read and write access to Firebase Storage.
4. IF an upload request exceeds 10 MB, THEN THE App's Storage security rules SHALL reject the upload and THE App SHALL display an error message indicating the file exceeds the maximum allowed size.

---

### Requirement 28: Form Validation and Error Handling

**User Story:** As a user, I want all forms to validate my input and display meaningful feedback, so that I understand what corrections to make before submitting.

#### Acceptance Criteria

1. WHEN a user attempts to submit a form, THE Validator SHALL validate all form fields before any network request is initiated.
2. IF a field fails validation, THEN THE App SHALL display an error message inline below the field without dismissing the form, and SHALL clear that inline error message when the user modifies the value of that field.
3. WHEN a network operation fails due to no internet connectivity, THE App SHALL display the message "No internet connection. Please check your network." and provide a retry action.
4. WHEN a Firestore or Storage operation fails for a reason other than connectivity, THE App SHALL display a user-readable error message that does not contain raw exception type names, stack traces, or platform error codes.
5. THE App SHALL display a loading indicator during all asynchronous operations and disable action buttons to prevent duplicate submissions.
6. IF an asynchronous operation does not complete within 30 seconds, THEN THE App SHALL cancel the operation, hide the loading indicator, re-enable the action button, and display an error message indicating a timeout occurred.

---

### Requirement 29: Role-Based Navigation and Access Control

**User Story:** As a user, I want navigation that respects my role and account state, so that I cannot access screens intended for other roles.

#### Acceptance Criteria

1. THE Router SHALL define separate navigation stacks for Entrepreneur, Investor, and Administrator roles.
2. WHEN an authenticated user navigates to a route restricted to a different role, THE Router SHALL redirect the user to their role-appropriate home screen without displaying the restricted screen.
3. WHEN an authenticated user's account status changes to blocked while a session is active, THE App SHALL sign out the user via THE Auth_Service, and THE Router SHALL navigate to the Login screen displaying the message "Your account has been suspended."
4. WHEN a session token expires or becomes invalid, THE App SHALL detect the auth state change and THE Router SHALL navigate to the Login screen.

---

### Requirement 30: Proposal and Profile Serialization

**User Story:** As a developer, I want all data models to serialize and deserialize consistently with Firestore, so that data integrity is maintained across reads and writes.

#### Acceptance Criteria

1. THE App's data models (User, EntrepreneurProfile, InvestorProfile, Proposal, Interest_Request, Conversation, Message, Notification, Report) SHALL each implement a `fromMap` factory constructor that deserializes a Firestore document map to the model.
2. THE App's data models SHALL each implement a `toMap` method that serializes the model to a Firestore-compatible map.
3. FOR ALL valid model instances, deserializing the result of serialization SHALL produce a model with field values and types identical to the original instance (round-trip property).
4. IF a `fromMap` call receives a map with a missing key or a value of an unexpected type for a required field, THEN THE App SHALL throw an exception indicating which field caused the failure without returning a partially constructed model.
5. THE App's Validator SHALL reject and not persist any model that contains a null value in a required non-nullable field, and SHALL return an error indicating which field is null.

---

### Requirement 31: Testing Coverage

**User Story:** As a developer, I want unit, widget, and integration tests that verify core functionality, so that regressions are caught before release.

#### Acceptance Criteria

1. THE App SHALL include unit tests for all Validator functions, verifying that valid inputs pass and that invalid inputs cause the Validator to return a non-null, non-empty, field-specific error string.
2. THE App SHALL include unit tests for all data model `fromMap` and `toMap` methods, verifying round-trip serialization for representative valid and edge-case inputs.
3. THE App SHALL include widget tests for the Login screen, Registration screen, Proposal Card widget, and the tab or route navigation present on both the Entrepreneur and Investor dashboard screens.
4. THE App SHALL include integration tests covering: the full Entrepreneur workflow (register → create profile → create proposal → view interest request → accept request), and the full Investor workflow (register → create profile → browse proposals → send interest request → view accepted request → open conversation).
5. THE App's test suite SHALL include at least one test for each public method of every service class and every Validator function.
6. WHEN tests are executed, THE App's test suite SHALL complete without any failing assertions.
