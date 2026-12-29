class SignupRequest {
  String upiId;
  String name;
  String password;
  String pin;
  String mobile;
  String deviceId;

  SignupRequest({
    required this.upiId,
    required this.name,
    required this.password,
    required this.pin,
    required this.mobile,
    required this.deviceId,
  });

  Map<String, dynamic> toJson() {
    return {
      'upiId': upiId,
      'name': name,
      'password': password,
      'pin': pin,
      'mobile': mobile,
      'deviceId': deviceId,
    };
  }
}
