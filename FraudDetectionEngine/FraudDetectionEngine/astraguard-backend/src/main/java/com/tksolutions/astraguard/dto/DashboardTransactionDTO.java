package com.tksolutions.astraguard.dto;

import java.time.Instant;

public class DashboardTransactionDTO {

    private String id;
    private String sender;
    private long amount;
    private String location;
    private double risk;
    private String status;
    private Instant ts;

    public DashboardTransactionDTO(
            String id,
            String sender,
            long amount,
            String location,
            double risk,
            String status,
            Instant ts
    ) {
        this.id = id;
        this.sender = sender;
        this.amount = amount;
        this.location = location;
        this.risk = risk;
        this.status = status;
        this.ts = ts;
    }

    public String getId() { return id; }
    public String getSender() { return sender; }
    public long getAmount() { return amount; }
    public String getLocation() { return location; }
    public double getRisk() { return risk; }
    public String getStatus() { return status; }
    public Instant getTs() { return ts; }
}