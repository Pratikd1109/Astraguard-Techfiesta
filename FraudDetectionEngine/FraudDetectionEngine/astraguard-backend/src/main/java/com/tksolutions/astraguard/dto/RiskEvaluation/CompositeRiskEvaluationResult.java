package com.tksolutions.astraguard.dto.RiskEvaluation;

import com.tksolutions.astraguard.service.risk.PolicyAction;

import java.util.ArrayList;
import java.util.List;

public class CompositeRiskEvaluationResult {

    private double riskScore;
    private PolicyAction decision;
    private List<String> reasons = new ArrayList<>();

    public double getRiskScore() {
        return riskScore;
    }

    public void setRiskScore(double riskScore) {
        this.riskScore = riskScore;
    }

    public PolicyAction getDecision() {
        return decision;
    }

    public void setDecision(PolicyAction decision) {
        this.decision = decision;
    }

    public List<String> getReasons() {
        return reasons;
    }

    public void setReasons(List<String> reasons) {
        this.reasons = reasons;
    }
}
