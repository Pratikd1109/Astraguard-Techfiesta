package com.tksolutions.astraguard.events;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class FraudEvent {

    private String transactionId;
    private String senderId;
    private String receiverId;
    private long amount;
    private String status;     // SUCCESS / FLAGGED / BLOCKED
    private double riskScore;
    private Instant createdAt;
    private String location;
}
