package com.tksolutions.astraguard.dto;
public class HourlyStatsDTO {

    private String hour;
    private long count;

    public HourlyStatsDTO(String hour, long count) {
        this.hour = hour;
        this.count = count;
    }

    public String getHour() { return hour; }
    public long getCount() { return count; }
}