package com.tksolutions.astraguard.model.entity.embedded;

import lombok.Data;

//
//public class LocationInfo {
//    private String city;
//    private String country;
//    // getters & setters
//
//    public String getCity() {
//        return city;
//    }
//
//    public void setCity(String city) {
//        this.city = city;
//    }
//
//    public String getCountry() {
//        return country;
//    }
//
//    public void setCountry(String country) {
//        this.country = country;
//    }
//}
@Data
public class LocationInfo {

    private String city;
    private String country;

    // NEW — REQUIRED FOR FINTECH-GRADE CHECKS
    private Double latitude;
    private Double longitude;
    private Long timestamp; // epoch millis from client
}
