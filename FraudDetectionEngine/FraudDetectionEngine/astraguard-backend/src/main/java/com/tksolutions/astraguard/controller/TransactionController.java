//    package com.tksolutions.astraguard.controller;
//
//    import com.tksolutions.astraguard.dto.*;
//    import com.tksolutions.astraguard.model.AuthUser;
//    import com.tksolutions.astraguard.model.entity.FraudReviewEntity;
//    import com.tksolutions.astraguard.model.entity.TransactionEntity;
//    import com.tksolutions.astraguard.repository.TransactionRepository;
//    import com.tksolutions.astraguard.repository.fraud.FraudReviewRepository;
//    import com.tksolutions.astraguard.service.TransactionHistoryService;
//    import com.tksolutions.astraguard.service.TransactionService;
//
//    import org.springframework.beans.factory.annotation.Autowired;
//    import org.springframework.data.domain.Sort;
//    import org.springframework.http.ResponseEntity;
//    import org.springframework.security.core.Authentication;
//    import org.springframework.security.core.context.SecurityContextHolder;
//    import org.springframework.web.bind.annotation.*;
//    import com.tksolutions.astraguard.dto.FraudAiEntryDTO;
//    import com.tksolutions.astraguard.repository.fraud.FraudEntryRepository;
//
//    import java.time.Instant;
//    import java.time.ZoneId;
//    import java.util.Comparator;
//    import java.util.List;
//    import java.util.Map;
//    import java.util.stream.Collectors;
//
//    @CrossOrigin(origins = "*")
//    @RestController
//    @RequestMapping("/transactions")
//    public class TransactionController {
//
//        @Autowired
//        private FraudReviewRepository fraudReviewRepository;
//
//        private final TransactionService transactionService;
//        private final TransactionHistoryService transactionHistoryService;
//        private final TransactionRepository transactionRepository;
//        @Autowired
//        private FraudEntryRepository fraudEntryRepository;
//
//        public TransactionController(
//                TransactionService transactionService,
//                TransactionHistoryService transactionHistoryService,
//                TransactionRepository transactionRepository
//        ) {
//            this.transactionService = transactionService;
//            this.transactionHistoryService = transactionHistoryService;
//            this.transactionRepository = transactionRepository;
//        }
//
//        // ───────────────── BANK SIDE (UNCHANGED) ─────────────────
//
//        @PostMapping("/transfer")
//        public ResponseEntity<TransactionResponse> createTransaction(
//                @RequestBody TransactionTransferRequest request) {
//
//            Authentication auth =
//                    SecurityContextHolder.getContext().getAuthentication();
//
//            if (auth == null || !auth.isAuthenticated()) {
//                throw new RuntimeException("User not authenticated");
//            }
//
//            AuthUser user = (AuthUser) auth.getPrincipal();
//
//            TransactionResponse response =
//                    transactionService.processTransaction(user, request);
//
//            return ResponseEntity.ok(response);
//        }
//
//        @GetMapping("/history")
//        public ResponseEntity<TransactionHistoryResponse> getTransactionHistory() {
//
//            AuthUser authUser = (AuthUser)
//                    SecurityContextHolder.getContext()
//                            .getAuthentication()
//                            .getPrincipal();
//
//            return ResponseEntity.ok(
//                    transactionHistoryService.getHistory(authUser)
//            );
//        }
//
//        @PostMapping("/override")
//        public ResponseEntity<?> overrideTransaction(
//                @RequestBody OverrideRequest request) {
//
//            TransactionResponse response =
//                    transactionService.overrideFlaggedTransaction(
//                            request.getTransactionId()
//                    );
//
//            return ResponseEntity.ok(response);
//        }
//
//        // ───────────────── FRAUD DASHBOARD (REPLICA DB) ─────────────────
//
//        private List<TransactionEntity> getReplicaTransactions() {
//
//            return fraudReviewRepository
//                    .findAll()
//                    .stream()
//                    .map(FraudReviewEntity::getSnapshot)
//                    .toList();
//        }
//
//        // =================== LIVE FEED ===================
//
//        @GetMapping("/dashboard")
//        public ResponseEntity<List<DashboardTransactionDTO>> getDashboardTransactions(
//                @RequestParam(defaultValue = "150") int limit
//        ) {
//
//            List<DashboardTransactionDTO> result =
//                    getReplicaTransactions()
//                            .stream()
//                            .sorted(Comparator.comparing(
//                                    TransactionEntity::getCreatedAt).reversed())
//                            .limit(limit)
//                            .map(this::mapToDashboardDTO)
//                            .toList();
//
//            return ResponseEntity.ok(result);
//        }
//
//        @GetMapping("/dashboard/latest")
//        public ResponseEntity<DashboardTransactionDTO> getLatestDashboardTransaction() {
//
//            TransactionEntity latest =
//                    getReplicaTransactions()
//                            .stream()
//                            .max(Comparator.comparing(
//                                    TransactionEntity::getCreatedAt))
//                            .orElse(null);
//
//            return ResponseEntity.ok(mapToDashboardDTO(latest));
//        }
//
//        // =================== KPIs ===================
//
//        @GetMapping("/dashboard/kpis")
//        public ResponseEntity<?> getDashboardKpis() {
//
//            List<TransactionEntity> transactions =
//                    getReplicaTransactions();
//
//            long total = transactions.size();
//
//            long flagged = transactions.stream()
//                    .filter(t -> "FLAGGED".equalsIgnoreCase(t.getStatus()))
//                    .count();
//
//            long blocked = transactions.stream()
//                    .filter(t -> "BLOCKED".equalsIgnoreCase(t.getStatus()))
//                    .count();
//
//            double fraudRate = total == 0 ? 0 :
//                    ((double) (flagged + blocked) / total) * 100;
//
//            double avgRisk = transactions.stream()
//                    .mapToDouble(t -> t.getRisk() != null
//                            ? t.getRisk().getRiskScore()
//                            : 0)
//                    .average()
//                    .orElse(0);
//
//            Instant oneHourAgo = Instant.now().minusSeconds(3600);
//
//            long highRisk1h = transactions.stream()
//                    .filter(t -> t.getRisk() != null &&
//                            t.getRisk().getRiskScore() > 0.8)
//                    .filter(t -> t.getCreatedAt() != null &&
//                            t.getCreatedAt().isAfter(oneHourAgo))
//                    .count();
//
//            return ResponseEntity.ok(
//                    new KpiResponseDTO(
//                            total,
//                            flagged,
//                            blocked,
//                            Math.round(fraudRate * 100.0) / 100.0,
//                            Math.round(avgRisk * 1000.0) / 1000.0,
//                            highRisk1h
//                    )
//            );
//        }
//
//        // =================== TIMESERIES ===================
//
//        @GetMapping("/dashboard/timeseries")
//        public ResponseEntity<List<TimeSeriesDTO>> getTimeSeries() {
//
//            List<TransactionEntity> transactions =
//                    getReplicaTransactions();
//
//            Map<String, List<TransactionEntity>> grouped =
//                    transactions.stream()
//                            .filter(t -> t.getCreatedAt() != null)
//                            .collect(Collectors.groupingBy(t -> {
//
//                                int hour = t.getCreatedAt()
//                                        .atZone(ZoneId.systemDefault())
//                                        .getHour();
//
//                                int minute = t.getCreatedAt()
//                                        .atZone(ZoneId.systemDefault())
//                                        .getMinute();
//
//                                int bucket = (minute / 15) * 15;
//
//                                return hour + ":" + String.format("%02d", bucket);
//                            }));
//
//            List<TimeSeriesDTO> result =
//                    grouped.entrySet()
//                            .stream()
//                            .map(e -> new TimeSeriesDTO(
//                                    e.getKey(),
//                                    e.getValue().stream()
//                                            .filter(t -> "BLOCKED"
//                                                    .equalsIgnoreCase(t.getStatus()))
//                                            .count(),
//                                    e.getValue().stream()
//                                            .filter(t -> "FLAGGED"
//                                                    .equalsIgnoreCase(t.getStatus()))
//                                            .count()
//                            ))
//                            .sorted(Comparator.comparing(TimeSeriesDTO::getLabel))
//                            .toList();
//
//            return ResponseEntity.ok(result);
//        }
//
//        // =================== HOURLY ===================
//
//        @GetMapping("/dashboard/hourly")
//        public ResponseEntity<List<HourlyStatsDTO>> getHourlyStats() {
//
//            Instant now = Instant.now();
//            Instant twelveHoursAgo = now.minusSeconds(43200);
//
//            List<TransactionEntity> transactions =
//                    getReplicaTransactions()
//                            .stream()
//                            .filter(t -> t.getCreatedAt() != null &&
//                                    t.getCreatedAt().isAfter(twelveHoursAgo))
//                            .toList();
//
//            Map<Integer, Long> grouped =
//                    transactions.stream()
//                            .collect(Collectors.groupingBy(
//                                    t -> t.getCreatedAt()
//                                            .atZone(ZoneId.systemDefault())
//                                            .getHour(),
//                                    Collectors.counting()
//                            ));
//
//            List<HourlyStatsDTO> result =
//                    grouped.entrySet()
//                            .stream()
//                            .map(e -> new HourlyStatsDTO(
//                                    e.getKey() + ":00",
//                                    e.getValue()
//                            ))
//                            .sorted(Comparator.comparing(HourlyStatsDTO::getHour))
//                            .toList();
//
//            return ResponseEntity.ok(result);
//        }
//
//        // =================== GEO ===================
//
//        @GetMapping("/dashboard/geo")
//        public ResponseEntity<List<GeoStatsDTO>> getGeoStats() {
//
//            Map<String, Long> grouped =
//                    getReplicaTransactions()
//                            .stream()
//                            .filter(t -> t.getLocation() != null)
//                            .collect(Collectors.groupingBy(
//                                    t -> t.getLocation().getCity(),
//                                    Collectors.counting()
//                            ));
//
//            List<GeoStatsDTO> result =
//                    grouped.entrySet()
//                            .stream()
//                            .map(e -> new GeoStatsDTO(
//                                    e.getKey(),
//                                    e.getValue()
//                            ))
//                            .toList();
//
//            return ResponseEntity.ok(result);
//        }
//
//        // =================== MAPPER ===================
//
//        private DashboardTransactionDTO mapToDashboardDTO(
//                TransactionEntity entity) {
//
//            if (entity == null) return null;
//
//            return new DashboardTransactionDTO(
//                    entity.getId(),
//                    entity.getSenderId(),
//                    entity.getAmount(),
//                    entity.getLocation() != null
//                            ? entity.getLocation().getCity()
//                            : "Unknown",
//                    entity.getRisk() != null
//                            ? entity.getRisk().getRiskScore()
//                            : 0.0,
//                    entity.getStatus().toLowerCase(),
//                    entity.getCreatedAt()
//            );
//        }
//
//
//        @PostMapping("/review/approve")
//        public ResponseEntity<?> approveTransactions(
//                @RequestBody ReviewDecisionRequest request) {
//
//            transactionService.approveTransactions(
//                    request.getTransactionIds(),
//                    request.getReason(),
//                    request.getNote()
//            );
//
//            return ResponseEntity.ok("Approved successfully");
//        }
//
//
//    //    @GetMapping("/fraud-entry/{txnId}")
//    //    public ResponseEntity<FraudAiEntryDTO> getFraudEntry(@PathVariable String txnId) {
//    //
//    //        return fraudEntryRepository.findByTransactionToken(txnId)
//    //                .map(doc -> new FraudAiEntryDTO(
//    //                        String.valueOf(doc.get("transaction_token")),
//    //                        String.valueOf(doc.get("ai_reasoning")),
//    //                        String.valueOf(doc.get("ai_verdict"))
//    //                ))
//    //                .map(ResponseEntity::ok)
//    //                .orElse(ResponseEntity.notFound().build());
//    //    }
//
//        @GetMapping("/fraud-entry/{txnId}")
//        public ResponseEntity<FraudAiEntryDTO> getFraudEntry(@PathVariable String txnId) {
//            System.out.println(fraudEntryRepository.findAll().size());
//            return fraudEntryRepository.findByTransactionToken(txnId)
//                    .map(doc -> new FraudAiEntryDTO(
//                            doc.getTransactionToken(),
//                            doc.getAiReasoning(),
//                            doc.getAiVerdict()
//                    ))
//                    .map(ResponseEntity::ok)
//                    .orElse(ResponseEntity.notFound().build());
//
//        }
//    }


//new modified logic - this now fetches the dashboard data from the transactions collection
//date : 27/03/26
package com.tksolutions.astraguard.controller;

import com.tksolutions.astraguard.dto.*;
import com.tksolutions.astraguard.model.AuthUser;
import com.tksolutions.astraguard.model.entity.TransactionEntity;
import com.tksolutions.astraguard.repository.TransactionRepository;
import com.tksolutions.astraguard.service.TransactionHistoryService;
import com.tksolutions.astraguard.service.TransactionService;
import com.tksolutions.astraguard.repository.fraud.FraudEntryRepository;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.domain.Sort;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.time.Instant;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@CrossOrigin(origins = "*")
@RestController
@RequestMapping("/transactions")
public class TransactionController {

    private final TransactionService transactionService;
    private final TransactionHistoryService transactionHistoryService;
    private final TransactionRepository transactionRepository;

    @Autowired
    private FraudEntryRepository fraudEntryRepository;

    public TransactionController(
            TransactionService transactionService,
            TransactionHistoryService transactionHistoryService,
            TransactionRepository transactionRepository
    ) {
        this.transactionService = transactionService;
        this.transactionHistoryService = transactionHistoryService;
        this.transactionRepository = transactionRepository;
    }

    // ================= BANK SIDE =================

    @PostMapping("/transfer")
    public ResponseEntity<TransactionResponse> createTransaction(
            @RequestBody TransactionTransferRequest request) {

        AuthUser user = (AuthUser)
                SecurityContextHolder.getContext()
                        .getAuthentication()
                        .getPrincipal();

        TransactionResponse response =
                transactionService.processTransaction(user, request);

        return ResponseEntity.ok(response);
    }

    @GetMapping("/history")
    public ResponseEntity<TransactionHistoryResponse> getTransactionHistory() {

        AuthUser authUser = (AuthUser)
                SecurityContextHolder.getContext()
                        .getAuthentication()
                        .getPrincipal();

        return ResponseEntity.ok(
                transactionHistoryService.getHistory(authUser)
        );
    }

    @PostMapping("/override")
    public ResponseEntity<?> overrideTransaction(
            @RequestBody OverrideRequest request) {

        TransactionResponse response =
                transactionService.overrideFlaggedTransaction(
                        request.getTransactionId()
                );

        return ResponseEntity.ok(response);
    }

    // ================= DASHBOARD =================

    @GetMapping("/dashboard")
    public ResponseEntity<List<DashboardTransactionDTO>> getDashboardTransactions(
            @RequestParam(defaultValue = "150") int limit
    ) {

        List<DashboardTransactionDTO> result =
                transactionRepository
                        .findAll(Sort.by(Sort.Direction.DESC, "createdAt"))
                        .stream()
                        .limit(limit)
                        .map(this::mapToDashboardDTO)
                        .toList();

        return ResponseEntity.ok(result);
    }

    @GetMapping("/dashboard/latest")
    public ResponseEntity<DashboardTransactionDTO> getLatestDashboardTransaction() {

        TransactionEntity latest =
                transactionRepository
                        .findAll(Sort.by(Sort.Direction.DESC, "createdAt"))
                        .stream()
                        .findFirst()
                        .orElse(null);

        return ResponseEntity.ok(mapToDashboardDTO(latest));
    }

    // ================= KPIs =================

    @GetMapping("/dashboard/kpis")
    public ResponseEntity<?> getDashboardKpis() {

        List<TransactionEntity> transactions =
                transactionRepository.findAll();

        long total = transactions.size();

        long flagged = transactions.stream()
                .filter(t -> "FLAGGED".equalsIgnoreCase(t.getStatus()))
                .count();

        long blocked = transactions.stream()
                .filter(t -> "BLOCKED".equalsIgnoreCase(t.getStatus()))
                .count();

        double fraudRate = total == 0 ? 0 :
                ((double) (flagged + blocked) / total) * 100;

        double avgRisk = transactions.stream()
                .mapToDouble(t -> t.getRisk() != null
                        ? t.getRisk().getRiskScore()
                        : 0)
                .average()
                .orElse(0);

        Instant oneHourAgo = Instant.now().minusSeconds(3600);

        long highRisk1h = transactions.stream()
                .filter(t -> t.getRisk() != null &&
                        t.getRisk().getRiskScore() > 0.8)
                .filter(t -> t.getCreatedAt() != null &&
                        t.getCreatedAt().isAfter(oneHourAgo))
                .count();

        return ResponseEntity.ok(
                new KpiResponseDTO(
                        total,
                        flagged,
                        blocked,
                        Math.round(fraudRate * 100.0) / 100.0,
                        Math.round(avgRisk * 1000.0) / 1000.0,
                        highRisk1h
                )
        );
    }

    // ================= TIMESERIES =================

    @GetMapping("/dashboard/timeseries")
    public ResponseEntity<List<TimeSeriesDTO>> getTimeSeries() {

        List<TransactionEntity> transactions =
                transactionRepository.findAll();

        Map<String, List<TransactionEntity>> grouped =
                transactions.stream()
                        .filter(t -> t.getCreatedAt() != null)
                        .collect(Collectors.groupingBy(t -> {

                            int hour = t.getCreatedAt()
                                    .atZone(ZoneId.systemDefault())
                                    .getHour();

                            int minute = t.getCreatedAt()
                                    .atZone(ZoneId.systemDefault())
                                    .getMinute();

                            int bucket = (minute / 15) * 15;

                            return hour + ":" + String.format("%02d", bucket);
                        }));

        List<TimeSeriesDTO> result =
                grouped.entrySet()
                        .stream()
                        .map(e -> new TimeSeriesDTO(
                                e.getKey(),
                                e.getValue().stream()
                                        .filter(t -> "BLOCKED".equalsIgnoreCase(t.getStatus()))
                                        .count(),
                                e.getValue().stream()
                                        .filter(t -> "FLAGGED".equalsIgnoreCase(t.getStatus()))
                                        .count()
                        ))
                        .sorted(Comparator.comparing(TimeSeriesDTO::getLabel))
                        .toList();

        return ResponseEntity.ok(result);
    }

    // ================= HOURLY =================

    @GetMapping("/dashboard/hourly")
    public ResponseEntity<List<HourlyStatsDTO>> getHourlyStats() {

        Instant now = Instant.now();
        Instant twelveHoursAgo = now.minusSeconds(43200);

        List<TransactionEntity> transactions =
                transactionRepository.findAll()
                        .stream()
                        .filter(t -> t.getCreatedAt() != null &&
                                t.getCreatedAt().isAfter(twelveHoursAgo))
                        .toList();

        Map<Integer, Long> grouped =
                transactions.stream()
                        .collect(Collectors.groupingBy(
                                t -> t.getCreatedAt()
                                        .atZone(ZoneId.systemDefault())
                                        .getHour(),
                                Collectors.counting()
                        ));

        List<HourlyStatsDTO> result =
                grouped.entrySet()
                        .stream()
                        .map(e -> new HourlyStatsDTO(
                                e.getKey() + ":00",
                                e.getValue()
                        ))
                        .sorted(Comparator.comparing(HourlyStatsDTO::getHour))
                        .toList();

        return ResponseEntity.ok(result);
    }

    // ================= GEO =================

    @GetMapping("/dashboard/geo")
    public ResponseEntity<List<GeoStatsDTO>> getGeoStats() {

        Map<String, Long> grouped =
                transactionRepository.findAll()
                        .stream()
                        .filter(t -> t.getLocation() != null)
                        .collect(Collectors.groupingBy(
                                t -> t.getLocation().getCity(),
                                Collectors.counting()
                        ));

        List<GeoStatsDTO> result =
                grouped.entrySet()
                        .stream()
                        .map(e -> new GeoStatsDTO(
                                e.getKey(),
                                e.getValue()
                        ))
                        .toList();

        return ResponseEntity.ok(result);
    }

    // ================= MAPPER =================

    private DashboardTransactionDTO mapToDashboardDTO(TransactionEntity entity) {

        if (entity == null) return null;

        return new DashboardTransactionDTO(
                entity.getId(),
                entity.getSenderId(),
                entity.getAmount(),
                entity.getLocation() != null
                        ? entity.getLocation().getCity()
                        : "Unknown",
                entity.getRisk() != null
                        ? entity.getRisk().getRiskScore()
                        : 0.0,
                entity.getStatus().toLowerCase(),
                entity.getCreatedAt()
        );
    }

    // ================= REVIEW =================

    @PostMapping("/review/approve")
    public ResponseEntity<?> approveTransactions(
            @RequestBody ReviewDecisionRequest request) {

        transactionService.approveTransactions(
                request.getTransactionIds(),
                request.getReason(),
                request.getNote()
        );

        return ResponseEntity.ok("Approved successfully");
    }

    // ================= AI FRAUD DETAILS =================

    @GetMapping("/fraud-entry/{txnId}")
    public ResponseEntity<FraudAiEntryDTO> getFraudEntry(@PathVariable String txnId) {

        return fraudEntryRepository.findByTransactionToken(txnId)
                .map(doc -> new FraudAiEntryDTO(
                        doc.getTransactionToken(),
                        doc.getAiReasoning(),
                        doc.getAiVerdict()
                ))
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }
}