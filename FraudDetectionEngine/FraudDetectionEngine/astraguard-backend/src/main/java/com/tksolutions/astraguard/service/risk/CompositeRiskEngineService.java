package com.tksolutions.astraguard.service.risk;

import com.tksolutions.astraguard.dto.RiskEvaluation.CompositeRiskEvaluationResult;
import com.tksolutions.astraguard.model.entity.TransactionEntity;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

@Service
public class CompositeRiskEngineService {

    private final LocationRiskEvaluatorService locationEvaluator;
    private final DeviceRiskEvaluatorService deviceEvaluator;
    private final NetworkRiskEvaluatorService networkEvaluator;

    public CompositeRiskEngineService(
            LocationRiskEvaluatorService locationEvaluator,
            DeviceRiskEvaluatorService deviceEvaluator,
            NetworkRiskEvaluatorService networkEvaluator
    ) {
        this.locationEvaluator = locationEvaluator;
        this.deviceEvaluator = deviceEvaluator;
        this.networkEvaluator = networkEvaluator;
    }

    public CompositeRiskEvaluationResult evaluateRisk(
            TransactionEntity currentTxn,
            Optional<TransactionEntity> previousTxn
    ) {
        var locationRisk = locationEvaluator.evaluateLocationRisk(currentTxn, previousTxn);
        var deviceRisk   = deviceEvaluator.evaluateDeviceRisk(currentTxn, previousTxn);
        var networkRisk  = networkEvaluator.evaluateNetworkRisk(currentTxn, previousTxn);

        // HARD FRAUD OVERRIDE — impossible travel (location score >= 0.9)
        if (locationRisk.getRiskScore() >= 0.9) {
            CompositeRiskEvaluationResult hardBlock = new CompositeRiskEvaluationResult();
            hardBlock.setRiskScore(1.0);
            hardBlock.setDecision(PolicyAction.BLOCK);
            hardBlock.setReasons(locationRisk.getReasons());
            return hardBlock;
        }

        double finalScore =
                (locationRisk.getRiskScore() * 0.5) +
                (deviceRisk.getRiskScore()   * 0.3) +
                (networkRisk.getRiskScore()  * 0.2);

        List<String> allReasons = new ArrayList<>();
        allReasons.addAll(locationRisk.getReasons());
        allReasons.addAll(deviceRisk.getReasons());
        allReasons.addAll(networkRisk.getReasons());

        PolicyAction decision;

        if (finalScore >= 0.8) {
            decision = PolicyAction.BLOCK;
        } else if (finalScore >= 0.5) {
            decision = PolicyAction.STEP_UP_AUTH;
        } else {
            decision = PolicyAction.ALLOW;
        }

        CompositeRiskEvaluationResult result = new CompositeRiskEvaluationResult();
        result.setRiskScore(finalScore);
        result.setDecision(decision);
        result.setReasons(allReasons);

        return result;
    }
}
