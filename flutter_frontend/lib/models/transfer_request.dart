class TransferRequest {
  String toUpi;
  int amount;
  String pin;
  String transactionType;
  Device device;
  Location location;

  TransferRequest({
    required this.toUpi,
    required this.amount,
    required this.pin,
    required this.transactionType,
    required this.device,
    required this.location,
  });

  Map<String, dynamic> toJson() {
    return {
      'toUpi': toUpi,
      'amount': amount,
      'pin': pin,
      'transactionType': transactionType,
      'device': device.toJson(),
      'location': location.toJson(),
    };
  }
}

class Device {
  String deviceId;
  String deviceType;

  Device({
    required this.deviceId,
    required this.deviceType,
  });

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'deviceType': deviceType,
    };
  }
}

class Location {
  double latitude;
  double longitude;
  String city;
  String country;
  int timestamp;

  Location({
    required this.latitude,
    required this.longitude,
    required this.city,
    required this.country,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'city': city,
      'country': country,
      'timestamp': timestamp,
    };
  }
}
