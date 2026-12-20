class AuthUser {
  final String id;
  final String email;
  final String fullName;
  final String role;
  final String groupName;
  final String course;
  final String sessionToken;

  const AuthUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.groupName,
    required this.course,
    this.sessionToken = '',
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['fullName'] as String,
      role: json['role'] as String,
      groupName: json['groupName'] as String,
      course: json['course'] as String,
      sessionToken:
          json['token'] as String? ?? json['sessionToken'] as String? ?? '',
    );
  }
}

sealed class AuthResult {
  const AuthResult();
}

class AuthSuccess extends AuthResult {
  final AuthUser user;
  const AuthSuccess(this.user);
}

class AuthFailure extends AuthResult {
  final String message;
  final int remainingAttempts;
  final DateTime? lockedUntil;

  const AuthFailure({
    required this.message,
    this.remainingAttempts = 0,
    this.lockedUntil,
  });
}
