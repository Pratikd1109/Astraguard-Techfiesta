package com.tksolutions.astraguard.dto;

public class TimeSeriesDTO {

    private String label;
    private long fraud;
    private long flagged;

    public TimeSeriesDTO(String label, long fraud, long flagged) {
        this.label = label;
        this.fraud = fraud;
        this.flagged = flagged;
    }

    public String getLabel() { return label; }
    public long getFraud() { return fraud; }
    public long getFlagged() { return flagged; }
}