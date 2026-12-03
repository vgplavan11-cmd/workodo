enum UserRole {
  teamLead('TEAM_LEAD'),
  teamMember('TEAM_MEMBER');

  const UserRole(this.apiValue);
  final String apiValue;

  static UserRole fromApi(String value) {
    return value == 'TEAM_LEAD' ? UserRole.teamLead : UserRole.teamMember;
  }

  String get displayName => this == UserRole.teamLead ? 'Team Lead' : 'Team Member';
}

class AppUser {
  const AppUser({
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  final String userId;
  final String name;
  final String email;
  final UserRole role;
  final DateTime createdAt;

  bool get isTeamLead => role == UserRole.teamLead;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      userId: json['userId'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      role: UserRole.fromApi(json['role'] as String),
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
