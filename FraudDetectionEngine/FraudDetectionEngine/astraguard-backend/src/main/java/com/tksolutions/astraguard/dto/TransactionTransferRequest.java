//package com.tksolutions.astraguard.dto;
//
//import lombok.Data;
//
//@Data
//public class TransactionTransferRequest {
//
//    private String toUpi;
//    private Long amount;
//    private String pin;
//    private String transactionType;
//    private Device device;
//    private Location location;
//
//
//    @Data
//    public static class Device {
//        private String deviceId;
//        private String deviceType;
//    }
//
//    @Data
//    public static class Location {
//        private String city;
//        private String country;
//    }
//}
package com.tksolutions.astraguard.dto;

import lombok.Data;

@Data
public class TransactionTransferRequest {

    private String toUpi;
    private Long amount;          // Amount in rupees (int is OK for UPI demo)
    private String pin;
    private String transactionType;

    private Device device;
    private Location location;

    // ==========================
    // DEVICE METADATA
    // ==========================
    @Data
    public static class Device {
        private String deviceId;     // Stable device identifier
        private String deviceType;   // ANDROID / IOS / WEB
    }

    // ==========================
    // LOCATION METADATA (CRITICAL)
    // ==========================
    @Data
    public static class Location {

        // Raw GPS coordinates
        private Double latitude;     // e.g. 19.0760
        private Double longitude;    // e.g. 72.8777

        // Human-readable info (derived on client)
        private String city;         // Mumbai
        private String country;      // IN

        // Client-side timestamp (epoch millis)
        private Long timestamp;      // Used for velocity checks
    }
}
