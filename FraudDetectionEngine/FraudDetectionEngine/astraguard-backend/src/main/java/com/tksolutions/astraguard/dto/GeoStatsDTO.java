package com.tksolutions.astraguard.dto;

public class GeoStatsDTO {

    private String city;
    private long count;

    public GeoStatsDTO(String city, long count) {
        this.city = city;
        this.count = count;
    }

    public String getCity() { return city; }
    public long getCount() { return count; }
}