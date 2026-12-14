import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an Entrepreneur's professional profile
/// 
/// This model contains profile information for entrepreneurs including
/// their professional background, bio, location, and social links.
/// 
/// Requirements: 7.1, 7.5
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

  /// Creates an EntrepreneurProfile from a Firestore document map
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

  /// Converts the EntrepreneurProfile to a Firestore document map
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

  /// Creates a copy of this EntrepreneurProfile with the given fields replaced
  EntrepreneurProfile copyWith({
    String? userId,
    String? displayName,
    String? profilePhotoUrl,
    String? bio,
    String? professionalBackground,
    String? location,
    String? websiteUrl,
    String? linkedInUrl,
    DateTime? updatedAt,
  }) {
    return EntrepreneurProfile(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      bio: bio ?? this.bio,
      professionalBackground: professionalBackground ?? this.professionalBackground,
      location: location ?? this.location,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      linkedInUrl: linkedInUrl ?? this.linkedInUrl,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is EntrepreneurProfile &&
        other.userId == userId &&
        other.displayName == displayName &&
        other.profilePhotoUrl == profilePhotoUrl &&
        other.bio == bio &&
        other.professionalBackground == professionalBackground &&
        other.location == location &&
        other.websiteUrl == websiteUrl &&
        other.linkedInUrl == linkedInUrl &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      userId,
      displayName,
      profilePhotoUrl,
      bio,
      professionalBackground,
      location,
      websiteUrl,
      linkedInUrl,
      updatedAt,
    );
  }

  @override
  String toString() {
    return 'EntrepreneurProfile(userId: $userId, displayName: $displayName, bio: $bio, location: $location)';
  }
}
