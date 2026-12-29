class LoginResponse {
  String token;
  User user;

  LoginResponse({
    required this.token,
    required this.user,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      token: json['token'] ?? '',
      user: User.fromJson(json['user'] ?? {}),
    );
  }
}

class User {
  String upiId;
  String name;

  User({
    required this.upiId,
    required this.name,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      upiId: json['upiId'] ?? '',
      name: json['name'] ?? '',
    );
  }
}
