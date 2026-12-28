package com.tksolutions.astraguard.service;

import com.tksolutions.astraguard.dto.KpiResponseDTO;
import com.tksolutions.astraguard.model.entity.TransactionEntity;
import com.tksolutions.astraguard.repository.TransactionRepository;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.List;

@Service
public class StatsService {

    private final TransactionRepository repository;

    public StatsService(TransactionRepository repository) {
        this.repository = repository;
    }

    public KpiResponseDTO getKpis() {

        List<TransactionEntity> transactions = repository.findAll();

        long total = transactions.size();

        long flagged = transactions.stream()
                .filter(t -> "FLAGGED".equals(t.getStatus()))
                .count();

        long blocked = transactions.stream()
                .filter(t -> "BLOCKED".equals(t.getStatus()))
                .count();

        double fraudRate = total == 0 ? 0 :
                ((double) (flagged + blocked) / total) * 100;

        // Guard: transactions blocked by the rule engine before the ML call
        // have no RiskInfo — skip them when computing the average score.
        double avgRisk = transactions.stream()
                .filter(t -> t.getRisk() != null)
                .mapToDouble(t -> t.getRisk().getRiskScore())
                .average()
                .orElse(0);

        Instant oneHourAgo = Instant.now().minusSeconds(3600);

        long highRisk1h = transactions.stream()
                .filter(t -> t.getRisk() != null)
                .filter(t -> t.getRisk().getRiskScore() > 0.8)
                .filter(t -> t.getCreatedAt() != null &&
                             t.getCreatedAt().isAfter(oneHourAgo))
                .count();

        return new KpiResponseDTO(
                total,
                flagged,
                blocked,
                Math.round(fraudRate * 100.0) / 100.0,
                Math.round(avgRisk * 1000.0) / 1000.0,
                highRisk1h
        );
    }
}
