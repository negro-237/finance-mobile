class User {
  final int id;
  final String email;
  final String? firstName;
  final String? lastName;
  final bool emailVerified;

  const User({
    required this.id,
    required this.email,
    this.firstName,
    this.lastName,
    required this.emailVerified,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      email: json['email'] as String,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      emailVerified:
          json['emailVerified'] as bool? ?? false,
    );
  }
}