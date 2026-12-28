package com.tksolutions.astraguard.dto;

import java.util.List;

public class ReviewDecisionRequest {

    private List<String> transactionIds;
    private String reason;
    private String note;

    public List<String> getTransactionIds() { return transactionIds; }
    public void setTransactionIds(List<String> transactionIds) { this.transactionIds = transactionIds; }

    public String getReason() { return reason; }
    public void setReason(String reason) { this.reason = reason; }

    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }
}