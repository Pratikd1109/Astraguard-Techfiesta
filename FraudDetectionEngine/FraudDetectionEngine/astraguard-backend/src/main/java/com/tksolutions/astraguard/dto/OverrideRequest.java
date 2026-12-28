package com.tksolutions.astraguard.dto;

public class OverrideRequest {

    private String transactionId;

    public OverrideRequest() {
    }

    public OverrideRequest(String transactionId) {
        this.transactionId = transactionId;
    }

    public String getTransactionId() {
        return transactionId;
    }

    public void setTransactionId(String transactionId) {
        this.transactionId = transactionId;
    }
}
