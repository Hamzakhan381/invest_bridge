import 'package:cloud_firestore/cloud_firestore.dart';

/// User model representing a registered user in the system.
/// 
/// Satisfies Requirements 1.4, 2.4
/// - Requirement 1.4: User registration stores Full Name, Email, Role, account status, and creation timestamp
/// - Requirement 2.4: Login checks account status and profile completion state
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

  /// Factory constructor for Firestore deserialization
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

  /// Method for Firestore serialization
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

  /// Create a copy of the User with modified fields (immutable updates)
  User copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? role,
    String? accountStatus,
    bool? profileComplete,
    DateTime? createdAt,
    String? fcmToken,
  }) {
    return User(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
      profileComplete: profileComplete ?? this.profileComplete,
      createdAt: createdAt ?? this.createdAt,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is User &&
        other.uid == uid &&
        other.fullName == fullName &&
        other.email == email &&
        other.role == role &&
        other.accountStatus == accountStatus &&
        other.profileComplete == profileComplete &&
        other.createdAt == createdAt &&
        other.fcmToken == fcmToken;
  }

  @override
  int get hashCode {
    return uid.hashCode ^
        fullName.hashCode ^
        email.hashCode ^
        role.hashCode ^
        accountStatus.hashCode ^
        profileComplete.hashCode ^
        createdAt.hashCode ^
        fcmToken.hashCode;
  }

  @override
  String toString() {
    return 'User(uid: $uid, fullName: $fullName, email: $email, role: $role, accountStatus: $accountStatus, profileComplete: $profileComplete, createdAt: $createdAt, fcmToken: $fcmToken)';
  }
}
