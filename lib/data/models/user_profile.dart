enum AuthStatus { loggedOut, needsProfile, ready }

enum Gender { male, female, nonBinary, preferNotToSay }

extension GenderX on Gender {
  String get label => switch (this) {
        Gender.male => 'Male',
        Gender.female => 'Female',
        Gender.nonBinary => 'Non-binary',
        Gender.preferNotToSay => 'Prefer not to say',
      };

  static Gender fromName(String? value) => Gender.values.firstWhere(
        (g) => g.name == value,
        orElse: () => Gender.preferNotToSay,
      );
}

enum IdType { aadhaar, drivingLicence, passport, voterId }

extension IdTypeX on IdType {
  String get label => switch (this) {
        IdType.aadhaar => 'Aadhaar',
        IdType.drivingLicence => 'Driving Licence',
        IdType.passport => 'Passport',
        IdType.voterId => 'Voter ID',
      };

  static IdType fromName(String? value) => IdType.values.firstWhere(
        (t) => t.name == value,
        orElse: () => IdType.aadhaar,
      );
}

class UserProfile {
  final String phone;
  final String fullName;
  final String username;
  final Gender gender;
  final DateTime dateOfBirth;
  final IdType idType;
  final bool idSubmitted;
  final bool selfieSubmitted;
  final DateTime createdAt;
  final String bio;
  final int avatarSeed;
  final String emergencyContactName;
  final String emergencyContactPhone;

  const UserProfile({
    required this.phone,
    required this.fullName,
    required this.username,
    required this.gender,
    required this.dateOfBirth,
    required this.idType,
    this.idSubmitted = false,
    this.selfieSubmitted = false,
    required this.createdAt,
    this.bio = '',
    this.avatarSeed = 0,
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
  });

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Traveller';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'C';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  int get completionPercent {
    var score = 0;
    if (fullName.trim().isNotEmpty) score += 20;
    if (username.trim().isNotEmpty) score += 15;
    score += 5;
    score += 10;
    score += 10;
    if (idSubmitted) score += 20;
    if (selfieSubmitted) score += 20;
    return score.clamp(0, 100);
  }

  String get completionLabel {
    final percent = completionPercent;
    if (percent >= 100) return 'Profile complete';
    if (percent >= 80) return 'Almost there';
    return 'Add your verification photos';
  }

  UserProfile copyWith({
    String? phone,
    String? fullName,
    String? username,
    Gender? gender,
    DateTime? dateOfBirth,
    IdType? idType,
    bool? idSubmitted,
    bool? selfieSubmitted,
    DateTime? createdAt,
    String? bio,
    int? avatarSeed,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) {
    return UserProfile(
      phone: phone ?? this.phone,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      idType: idType ?? this.idType,
      idSubmitted: idSubmitted ?? this.idSubmitted,
      selfieSubmitted: selfieSubmitted ?? this.selfieSubmitted,
      createdAt: createdAt ?? this.createdAt,
      bio: bio ?? this.bio,
      avatarSeed: avatarSeed ?? this.avatarSeed,
      emergencyContactName:
          emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
    );
  }

  Map<String, dynamic> toJson() => {
        'phone': phone,
        'fullName': fullName,
        'username': username,
        'gender': gender.name,
        'dateOfBirth': dateOfBirth.toIso8601String(),
        'idType': idType.name,
        'idSubmitted': idSubmitted,
        'selfieSubmitted': selfieSubmitted,
        'createdAt': createdAt.toIso8601String(),
        'bio': bio,
        'avatarSeed': avatarSeed,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      phone: json['phone'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      username: json['username'] as String? ?? '',
      gender: GenderX.fromName(json['gender'] as String?),
      dateOfBirth: DateTime.tryParse(json['dateOfBirth'] as String? ?? '') ??
          DateTime(2000),
      idType: IdTypeX.fromName(json['idType'] as String?),
      idSubmitted: json['idSubmitted'] as bool? ?? false,
      selfieSubmitted: json['selfieSubmitted'] as bool? ?? false,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      bio: json['bio'] as String? ?? '',
      avatarSeed: json['avatarSeed'] as int? ?? 0,
      emergencyContactName: json['emergencyContactName'] as String? ?? '',
      emergencyContactPhone: json['emergencyContactPhone'] as String? ?? '',
    );
  }
}
