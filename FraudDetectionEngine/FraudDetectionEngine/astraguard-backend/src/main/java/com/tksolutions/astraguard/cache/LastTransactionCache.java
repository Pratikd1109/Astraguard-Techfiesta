package com.tksolutions.astraguard.cache;

import java.io.Serializable;

public class LastTransactionCache implements Serializable {

    private String city;
    private String country;
    private double latitude;
    private double longitude;
    private long timestamp;

    // ✅ NEW
    private String deviceId;

    private String deviceType;

    public LastTransactionCache() {}

    // ✅ Updated constructor
    public LastTransactionCache(
            String city,
            String country,
            double latitude,
            double longitude,
            long timestamp,
            String deviceId,
            String deviceType
    ) {
        this.city = city;
        this.country = country;
        this.latitude = latitude;
        this.longitude = longitude;
        this.timestamp = timestamp;
        this.deviceId = deviceId;
        this.deviceType = deviceType;
    }

    public String getCity() { return city; }
    public String getCountry() { return country; }
    public double getLatitude() { return latitude; }
    public double getLongitude() { return longitude; }
    public long getTimestamp() { return timestamp; }

    // ✅ NEW
    public String getDeviceId() { return deviceId; }

    public String getDeviceType() { return deviceType; }
    public void setDeviceType(String deviceType) { this.deviceType = deviceType; }

    public void setCity(String city) { this.city = city; }
    public void setCountry(String country) { this.country = country; }
    public void setLatitude(double latitude) { this.latitude = latitude; }
    public void setLongitude(double longitude) { this.longitude = longitude; }
    public void setTimestamp(long timestamp) { this.timestamp = timestamp; }

    // ✅ NEW
    public void setDeviceId(String deviceId) { this.deviceId = deviceId; }
}