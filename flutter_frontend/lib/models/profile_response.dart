class ProfileResponse {
  String upiId;
  String name;
  String mobile;

  ProfileResponse({
    required this.upiId,
    required this.name,
    required this.mobile,
  });

  factory ProfileResponse.fromJson(Map<String, dynamic> json) {
    return ProfileResponse(
      upiId: json['upiId'] ?? '',
      name: json['name'] ?? '',
      mobile: json['mobile'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'upiId': upiId,
      'name': name,
      'mobile': mobile,
    };
  }
}
