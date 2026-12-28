package com.tksolutions.astraguard.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import java.util.List;

@Data
@AllArgsConstructor
public class TransactionResponse {

    private String transactionId;
    private String status;
    private Double riskScore;
    private String message;
    private List<String> reasons;
}
