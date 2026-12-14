import 'package:cloud_firestore/cloud_firestore.dart';

/// InvestorProfile model representing an investor's profile information.
/// 
/// This model is used to store and retrieve investor profile data from Firestore.
/// It includes investment preferences, background information, and display details.
/// 
/// **Validates: Requirements 8.1, 8.4**
class InvestorProfile {
  /// The unique user ID of the investor (matches Firebase Auth UID)
  final String userId;

  /// The investor's display name (max 100 characters)
  final String displayName;

  /// URL to the investor's profile photo in Firebase Storage (optional)
  final String? profilePhotoUrl;

  /// A brief biography of the investor (max 500 characters)
  final String bio;

  /// The type of investor: 'angel', 'vc', 'private_equity', or 'individual'
  final String investorType;

  /// List of preferred industries for investment (1 to 20 selections)
  final List<String> preferredIndustries;

  /// Minimum investment amount the investor is willing to make (must be > 0)
  final double minInvestmentAmount;

  /// Maximum investment amount the investor is willing to make (must be >= minInvestmentAmount)
  final double maxInvestmentAmount;

  /// Currency code for investment amounts (e.g., 'USD', 'EUR', 'GBP')
  final String currency;

  /// Timestamp of the last profile update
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

  /// Creates an InvestorProfile from a Firestore document map.
  /// 
  /// Converts Firestore Timestamp to DateTime and handles null values appropriately.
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

  /// Converts the InvestorProfile to a Firestore-compatible map.
  /// 
  /// Converts DateTime to Firestore Timestamp for proper storage.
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

  /// Creates a copy of this InvestorProfile with the given fields replaced.
  /// 
  /// Allows for immutable updates to the profile data.
  InvestorProfile copyWith({
    String? userId,
    String? displayName,
    String? profilePhotoUrl,
    String? bio,
    String? investorType,
    List<String>? preferredIndustries,
    double? minInvestmentAmount,
    double? maxInvestmentAmount,
    String? currency,
    DateTime? updatedAt,
  }) {
    return InvestorProfile(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      bio: bio ?? this.bio,
      investorType: investorType ?? this.investorType,
      preferredIndustries: preferredIndustries ?? this.preferredIndustries,
      minInvestmentAmount: minInvestmentAmount ?? this.minInvestmentAmount,
      maxInvestmentAmount: maxInvestmentAmount ?? this.maxInvestmentAmount,
      currency: currency ?? this.currency,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is InvestorProfile &&
        other.userId == userId &&
        other.displayName == displayName &&
        other.profilePhotoUrl == profilePhotoUrl &&
        other.bio == bio &&
        other.investorType == investorType &&
        _listEquals(other.preferredIndustries, preferredIndustries) &&
        other.minInvestmentAmount == minInvestmentAmount &&
        other.maxInvestmentAmount == maxInvestmentAmount &&
        other.currency == currency &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return userId.hashCode ^
        displayName.hashCode ^
        profilePhotoUrl.hashCode ^
        bio.hashCode ^
        investorType.hashCode ^
        preferredIndustries.hashCode ^
        minInvestmentAmount.hashCode ^
        maxInvestmentAmount.hashCode ^
        currency.hashCode ^
        updatedAt.hashCode;
  }

  @override
  String toString() {
    return 'InvestorProfile(userId: $userId, displayName: $displayName, investorType: $investorType, preferredIndustries: $preferredIndustries, minInvestmentAmount: $minInvestmentAmount, maxInvestmentAmount: $maxInvestmentAmount, currency: $currency)';
  }

  /// Helper method to compare two lists for equality
  bool _listEquals<T>(List<T>? a, List<T>? b) {
    if (a == null) return b == null;
    if (b == null || a.length != b.length) return false;
    for (int index = 0; index < a.length; index += 1) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }
}
