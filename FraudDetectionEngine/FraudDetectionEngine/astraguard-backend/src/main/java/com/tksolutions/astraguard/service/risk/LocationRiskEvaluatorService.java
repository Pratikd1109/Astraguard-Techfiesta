package com.tksolutions.astraguard.service.risk;

import com.tksolutions.astraguard.dto.RiskEvaluation.LocationRiskEvaluationResult;
import com.tksolutions.astraguard.model.entity.TransactionEntity;
import com.tksolutions.astraguard.model.entity.embedded.LocationInfo;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

@Service
public class LocationRiskEvaluatorService {

    /**
     * Evaluates location-based fraud risk using:
     * - Distance between consecutive transactions
     * - Time gap
     * - Implied travel speed (geo-velocity)
     *
     * This mirrors real-world fintech "Impossible Travel" detection.
     */
    public LocationRiskEvaluationResult evaluateLocationRisk(
            TransactionEntity currentTxn,
            Optional<TransactionEntity> previousTxnOpt
    ) {

        LocationRiskEvaluationResult result = new LocationRiskEvaluationResult();
        List<String> reasons = new ArrayList<>();

        // No previous transaction → no baseline → no location risk
        if (previousTxnOpt.isEmpty()) {
            return result;
        }

        TransactionEntity prevTxn = previousTxnOpt.get();

        LocationInfo prevLoc = prevTxn.getLocation();
        LocationInfo currLoc = currentTxn.getLocation();

        // Safety checks (important in real systems)
        if (prevLoc == null || currLoc == null ||
                prevLoc.getLatitude() == null || prevLoc.getLongitude() == null ||
                currLoc.getLatitude() == null || currLoc.getLongitude() == null ||
                prevLoc.getTimestamp() == null || currLoc.getTimestamp() == null) {
            return result;
        }

        // -----------------------------
        // Distance Calculation (KM)
        double distanceKm = haversineDistance(
                prevLoc.getLatitude(),
                prevLoc.getLongitude(),
                currLoc.getLatitude(),
                currLoc.getLongitude()
        );

        // -----------------------------
        // Time Difference (seconds)
        long timeDiffSeconds =
                (currLoc.getTimestamp() - prevLoc.getTimestamp()) / 1000;

        // FIXED: Prevent division by zero if timestamps are identical
        if (timeDiffSeconds <= 0) {
            timeDiffSeconds = 1;
        }

        // -----------------------------
        // Speed (km/h)
        double speedKmph = (distanceKm / timeDiffSeconds) * 3600;

        double riskScore = 0.0;

        // 🚨 HARD FRAUD — Impossible travel
        if (speedKmph > 900) {
            riskScore = 0.9;
            reasons.add("Impossible travel detected (" + (int) speedKmph + " km/h)");
        }

        // ⚠️ High-risk travel
        else if (speedKmph > 300) {
            riskScore = 0.6;
            reasons.add("Unusually fast location change");
        }

        // ⚠️ Medium risk — large distance jump
        else if (distanceKm > 500) {
            riskScore = 0.35;
            reasons.add("Large distance between consecutive transactions");
        }

        // -----------------------------
        // City / Country heuristic (secondary signal)
        if (!prevLoc.getCountry().equalsIgnoreCase(currLoc.getCountry())) {
            reasons.add("Country changed between transactions");
            riskScore = Math.max(riskScore, 0.7);
        }

        if (!prevLoc.getCity().equalsIgnoreCase(currLoc.getCity())) {
            reasons.add("City changed between transactions");
            riskScore = Math.max(riskScore, 0.35);
        }

        // -----------------------------
        if (riskScore > 0) {
            result.setRiskScore(riskScore);
            result.setReasons(reasons);
        }

        return result;
    }

    /**
     * Haversine formula to calculate great-circle distance
     * between two GPS points.
     */
    private double haversineDistance(
            double lat1, double lon1,
            double lat2, double lon2
    ) {
        final int EARTH_RADIUS_KM = 6371;

        double dLat = Math.toRadians(lat2 - lat1);
        double dLon = Math.toRadians(lon2 - lon1);

        double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(lat1))
                * Math.cos(Math.toRadians(lat2))
                * Math.sin(dLon / 2)
                * Math.sin(dLon / 2);

        double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        return EARTH_RADIUS_KM * c;
    }
}
