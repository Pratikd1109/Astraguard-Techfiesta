package com.tksolutions.astraguard.dto.RiskEvaluation;

import java.util.ArrayList;
import java.util.List;

public class NetworkRiskEvaluationResult {

    private double riskScore = 0.0;
    private List<String> reasons = new ArrayList<>();

    public double getRiskScore() {
        return riskScore;
    }

    public void setRiskScore(double riskScore) {
        this.riskScore = riskScore;
    }

    public List<String> getReasons() {
        return reasons;
    }

    public void setReasons(List<String> reasons) {
        this.reasons = reasons;
    }
}