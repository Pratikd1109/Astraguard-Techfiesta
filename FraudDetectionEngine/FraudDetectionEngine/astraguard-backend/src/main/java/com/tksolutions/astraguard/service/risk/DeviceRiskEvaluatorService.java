package com.tksolutions.astraguard.service.risk;

import com.tksolutions.astraguard.dto.RiskEvaluation.DeviceRiskEvaluationResult;
import com.tksolutions.astraguard.model.entity.TransactionEntity;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

@Service
public class DeviceRiskEvaluatorService {

    public DeviceRiskEvaluationResult evaluateDeviceRisk(
            TransactionEntity currentTxn,
            Optional<TransactionEntity> previousTxnOpt
    ) {

        DeviceRiskEvaluationResult result = new DeviceRiskEvaluationResult();
        List<String> reasons = new ArrayList<>();

        if (previousTxnOpt.isEmpty()) {
            return result;
        }

        TransactionEntity prevTxn = previousTxnOpt.get();

        if (prevTxn.getDevice() == null || currentTxn.getDevice() == null) {
            return result;
        }

        String prevDeviceId = prevTxn.getDevice().getDeviceId();
        String currDeviceId = currentTxn.getDevice().getDeviceId();

        if (prevDeviceId == null || currDeviceId == null) {
            return result;
        }

        double riskScore = 0.0;

        if (!prevDeviceId.equals(currDeviceId)) {
            riskScore = 0.3;
            reasons.add("New device detected");
        }

        if (riskScore > 0) {
            result.setRiskScore(riskScore);
            result.setReasons(reasons);
        }

        return result;
    }
}