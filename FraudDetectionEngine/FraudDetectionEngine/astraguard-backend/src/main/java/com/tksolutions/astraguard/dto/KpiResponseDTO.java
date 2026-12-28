package com.tksolutions.astraguard.dto;

public class KpiResponseDTO {

    private long total;
    private long flagged;
    private long blocked;
    private double fraudRate;
    private double avgRisk;
    private long highRisk1h;

    public KpiResponseDTO(long total, long flagged, long blocked,
                          double fraudRate, double avgRisk, long highRisk1h) {
        this.total = total;
        this.flagged = flagged;
        this.blocked = blocked;
        this.fraudRate = fraudRate;
        this.avgRisk = avgRisk;
        this.highRisk1h = highRisk1h;
    }

    public long getTotal() { return total; }
    public long getFlagged() { return flagged; }
    public long getBlocked() { return blocked; }
    public double getFraudRate() { return fraudRate; }
    public double getAvgRisk() { return avgRisk; }
    public long getHighRisk1h() { return highRisk1h; }
}