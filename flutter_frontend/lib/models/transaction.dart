class Transaction {
  String transactionId;
  String fromUpi;
  String toUpi;
  int amount;
  String status;
  String createdAt;

  Transaction({
    required this.transactionId,
    required this.fromUpi,
    required this.toUpi,
    required this.amount,
    required this.status,
    required this.createdAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      transactionId: json['transactionId'] ?? '',
      fromUpi: json['fromUpi'] ?? '',
      toUpi: json['toUpi'] ?? '',
      amount: json['amount'] ?? 0,
      status: json['status'] ?? '',
      createdAt: json['createdAt'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'transactionId': transactionId,
      'fromUpi': fromUpi,
      'toUpi': toUpi,
      'amount': amount,
      'status': status,
      'createdAt': createdAt,
    };
  }
}
