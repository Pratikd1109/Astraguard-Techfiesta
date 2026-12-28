package com.tksolutions.astraguard.service.risk;

import com.tksolutions.astraguard.dto.RiskEvaluation.NetworkRiskEvaluationResult;
import com.tksolutions.astraguard.model.entity.TransactionEntity;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

@Service
public class NetworkRiskEvaluatorService {

    public NetworkRiskEvaluationResult evaluateNetworkRisk(
            TransactionEntity currentTxn,
            Optional<TransactionEntity> previousTxnOpt
    ) {

        NetworkRiskEvaluationResult result = new NetworkRiskEvaluationResult();
        List<String> reasons = new ArrayList<>();

        if (previousTxnOpt.isEmpty()) {
            return result;
        }

        TransactionEntity prevTxn = previousTxnOpt.get();

        if (prevTxn.getNetwork() == null || currentTxn.getNetwork() == null) {
            return result;
        }

        String prevIp = prevTxn.getNetwork().getIpAddress();
        String currIp = currentTxn.getNetwork().getIpAddress();

        if (prevIp == null || currIp == null) {
            return result;
        }

        double riskScore = 0.0;

        if (!prevIp.equals(currIp)) {
            riskScore = 0.2;
            reasons.add("IP address changed");
        }

        if (riskScore > 0) {
            result.setRiskScore(riskScore);
            result.setReasons(reasons);
        }

        return result;
    }
}