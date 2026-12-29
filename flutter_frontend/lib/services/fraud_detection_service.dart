class FraudResult {
  final bool isFraud;
  final String reason;
  final double riskScore;

  FraudResult(this.isFraud, this.reason, this.riskScore);
}

class FraudDetectionService {
  static FraudResult check(String qrData) {

    // convert to lowercase
    String data = qrData.toLowerCase();

    // fake users
    List<String> fakeUsers = [
      "fakeuser@mockupi",
      "scammer@upi"
    ];

    if (fakeUsers.contains(data)) {
      return FraudResult(true, "Blacklisted user", 0.95);
    }

    // invalid format
    if (!data.contains("@upi") && !data.contains("@mockupi")) {
      return FraudResult(true, "Invalid UPI format", 0.80);
    }

    // safe
    return FraudResult(false, "Safe", 0.10);
  }
}