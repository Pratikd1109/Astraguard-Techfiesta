package com.tksolutions.astraguard.dto;

public class FraudAiEntryDTO {

    private String transactionToken;
    private String aiReasoning;
    private String aiVerdict;

    public FraudAiEntryDTO() {}

    public FraudAiEntryDTO(String transactionToken, String aiReasoning, String aiVerdict) {
        this.transactionToken = transactionToken;
        this.aiReasoning = aiReasoning;
        this.aiVerdict = aiVerdict;
    }

    public String getTransactionToken() {
        return transactionToken;
    }

    public void setTransactionToken(String transactionToken) {
        this.transactionToken = transactionToken;
    }

    public String getAiReasoning() {
        return aiReasoning;
    }

    public void setAiReasoning(String aiReasoning) {
        this.aiReasoning = aiReasoning;
    }

    public String getAiVerdict() {
        return aiVerdict;
    }

    public void setAiVerdict(String aiVerdict) {
        this.aiVerdict = aiVerdict;
    }
}