package com.tksolutions.astraguard.dto.RiskEvaluation;

import java.util.ArrayList;
import java.util.List;

public class LocationRiskEvaluationResult {

    /**
     * Normalized risk score (0.0 – 1.0)
     */
    private double riskScore = 0.0;

    /**
     * Human-readable fraud explanations
     */
    private final List<String> reasons = new ArrayList<>();

    public double getRiskScore() {
        return riskScore;
    }

    /**
     * Sets the risk score directly (preferred for geo-velocity logic)
     */
    public void setRiskScore(double riskScore) {
        this.riskScore = Math.min(riskScore, 1.0);
    }

    /**
     * Adds a reason without modifying score
     */
    public void addReason(String reason) {
        this.reasons.add(reason);
    }

    /**
     * Adds risk using MAX strategy (not additive)
     */
    public void addRisk(double risk, String reason) {
        this.riskScore = Math.max(this.riskScore, risk);
        this.reasons.add(reason);
    }

    public List<String> getReasons() {
        return reasons;
    }

    public boolean isRisky() {
        return riskScore >= 0.5;
    }

    public void setReasons(List<String> reasons) {
    }
}
