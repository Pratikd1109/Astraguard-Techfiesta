class TransferResponse {
  String transactionId;
  String status;
  double riskScore;
  String message;
  List<String> reasons;

  TransferResponse({
    required this.transactionId,
    required this.status,
    required this.riskScore,
    required this.message,
    required this.reasons,
  });

  factory TransferResponse.fromJson(Map<String, dynamic> json) {
    return TransferResponse(
      transactionId: json['transactionId'] ?? '',
      status: json['status'] ?? '',
      riskScore: (json['riskScore'] ?? 0).toDouble(),
      message: json['message'] ?? '',
      reasons: List<String>.from(json['reasons'] ?? []),
    );
  }
}
