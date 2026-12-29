class OverrideRequest {
  String transactionId;

  OverrideRequest({
    required this.transactionId,
  });

  Map<String, dynamic> toJson() {
    return {
      'transactionId': transactionId,
    };
  }
}
