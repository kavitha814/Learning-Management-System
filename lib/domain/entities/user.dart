class UserEntity {
  final String id;
  final String email;
  final String fullName;
  final DateTime joinedAt;
  final String role;

  const UserEntity({
    required this.id,
    required this.email,
    required this.fullName,
    required this.joinedAt,
    required this.role,
  });
}
