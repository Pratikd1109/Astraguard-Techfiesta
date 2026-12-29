class LoginRequest {
  String upiId;
  String password;

  LoginRequest({
    required this.upiId,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    return {
      'upiId': upiId,
      'password': password,
    };
  }
}
