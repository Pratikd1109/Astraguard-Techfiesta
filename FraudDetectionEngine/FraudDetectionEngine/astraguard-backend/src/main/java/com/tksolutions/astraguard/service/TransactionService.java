package com.tksolutions.astraguard.service;

import com.tksolutions.astraguard.cache.LastTransactionCache;
import com.tksolutions.astraguard.dto.RiskEvaluation.CompositeRiskEvaluationResult;
import com.tksolutions.astraguard.service.risk.PolicyAction;
import com.tksolutions.astraguard.dto.TransactionResponse;
import com.tksolutions.astraguard.dto.TransactionTransferRequest;
import com.tksolutions.astraguard.dto.RiskEvaluationResponse;
import com.tksolutions.astraguard.dto.ml.MlRiskRequest;
import com.tksolutions.astraguard.events.FraudEvent;
import com.tksolutions.astraguard.exception.*;
import com.tksolutions.astraguard.kafka.FraudEventProducer;
import com.tksolutions.astraguard.model.AuthUser;
import com.tksolutions.astraguard.model.entity.*;
import com.tksolutions.astraguard.model.entity.embedded.*;
import com.tksolutions.astraguard.repository.TransactionRepository;
import com.tksolutions.astraguard.repository.UserRepository;
import com.tksolutions.astraguard.repository.fraud.FraudReviewRepository;
import com.tksolutions.astraguard.service.cache.RedisCacheService;
import com.tksolutions.astraguard.service.feature.FeatureAssemblerService;
import com.tksolutions.astraguard.service.risk.CompositeRiskEngineService;
import com.tksolutions.astraguard.utils.PasswordUtil;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.*;
import java.util.concurrent.TimeUnit;

@Service
public class TransactionService {

    private final UserRepository userRepository;
    private final TransactionRepository transactionRepository;
    private final LedgerService ledgerService;
    private final RiskEngineClientService mlClient;
    private final FeatureAssemblerService featureAssembler;
    private final CompositeRiskEngineService compositeEngine;
    private final RedisCacheService redisCacheService;
    private final FraudEventProducer fraudEventProducer;
    private final FraudReviewRepository fraudReviewRepository;
    private final RedisTemplate<String,Object> redisTemplate;
    private final HttpServletRequest request;

    public TransactionService(
            UserRepository userRepository,
            TransactionRepository transactionRepository,
            LedgerService ledgerService,
            RiskEngineClientService mlClient,
            FeatureAssemblerService featureAssembler,
            CompositeRiskEngineService compositeEngine,
            RedisCacheService redisCacheService,
            FraudEventProducer fraudEventProducer,
            FraudReviewRepository fraudReviewRepository,
            RedisTemplate<String,Object> redisTemplate,
            HttpServletRequest request
    ) {
        this.userRepository = userRepository;
        this.transactionRepository = transactionRepository;
        this.ledgerService = ledgerService;
        this.mlClient = mlClient;
        this.featureAssembler = featureAssembler;
        this.compositeEngine = compositeEngine;
        this.redisCacheService = redisCacheService;
        this.fraudEventProducer = fraudEventProducer;
        this.fraudReviewRepository = fraudReviewRepository;
        this.redisTemplate = redisTemplate;
        this.request = request;
    }

    public TransactionResponse processTransaction(AuthUser authUser, TransactionTransferRequest req) {

        System.out.println("\n================ TRANSACTION START =================");
        System.out.println("User ID: " + authUser.getUserId());
        System.out.println("Receiver UPI: " + req.getToUpi());
        System.out.println("Amount: " + req.getAmount());

        try {
            redisTemplate.opsForValue().set("redis-test","ok");
            System.out.println("Redis connected");
        } catch (Exception e) {
            System.out.println("Redis unavailable");
        }

        System.out.println("\nLoading sender...");
        UserEntity sender = userRepository.findById(authUser.getUserId())
                .orElseThrow(() -> new RuntimeException("Sender not found"));

        System.out.println("Sender found: " + sender.getUpiId());
        System.out.println("Sender balance: " + sender.getCurrentBalance());

        System.out.println("\nValidating PIN...");
        if (!PasswordUtil.matches(req.getPin(), sender.getPinHash()))
            throw new InvalidPinException();

        System.out.println("PIN valid");

        if (sender.getCurrentBalance() < req.getAmount())
            throw new InsufficientBalanceException(sender.getCurrentBalance());

        System.out.println("Balance sufficient");

        System.out.println("\nLoading receiver...");
        UserEntity receiver = userRepository.findByUpiId(req.getToUpi())
                .orElseThrow(() -> new ReceiverNotFoundException(req.getToUpi()));

        System.out.println("Receiver found: " + receiver.getUpiId());
        System.out.println("Receiver balance: " + receiver.getCurrentBalance());

        String txnId = UUID.randomUUID().toString();
        System.out.println("\nCreating transaction: " + txnId);

        TransactionEntity txn = new TransactionEntity();
        txn.setId(txnId);
        txn.setSenderId(sender.getId());
        txn.setReceiverId(receiver.getId());
        txn.setAmount(req.getAmount());
        txn.setStatus("PENDING");
        txn.setTransactionType(req.getTransactionType());
        txn.setCreatedAt(Instant.now());
        txn.setUpdatedAt(Instant.now());

        LocationInfo loc = new LocationInfo();
        loc.setCity(req.getLocation().getCity());
        loc.setCountry(req.getLocation().getCountry());
        loc.setLatitude(req.getLocation().getLatitude());
        loc.setLongitude(req.getLocation().getLongitude());
        loc.setTimestamp(req.getLocation().getTimestamp());
        txn.setLocation(loc);

        System.out.println("\nLocation:");
        System.out.println("City: " + loc.getCity());
        System.out.println("Country: " + loc.getCountry());
        System.out.println("Latitude: " + loc.getLatitude());
        System.out.println("Longitude: " + loc.getLongitude());

        DeviceInfo dev = new DeviceInfo();
        dev.setDeviceId(req.getDevice().getDeviceId());
        dev.setDeviceType(req.getDevice().getDeviceType());
        txn.setDevice(dev);

        System.out.println("\nDevice:");
        System.out.println("Device ID: " + dev.getDeviceId());
        System.out.println("Device Type: " + dev.getDeviceType());

        NetworkInfo net = new NetworkInfo();
        net.setIpAddress(request.getRemoteAddr());
        txn.setNetwork(net);

        Optional<TransactionEntity> previousTxnOpt = Optional.empty();

        System.out.println("\nFetching previous transaction (Redis first)...");

        try {
            var cached = redisCacheService.getLastTransaction(sender.getId());

            if (cached.isPresent()) {
                System.out.println("Previous transaction loaded from Redis");

                LastTransactionCache c = cached.get();
                TransactionEntity temp = new TransactionEntity();

                LocationInfo ploc = new LocationInfo();
                ploc.setCity(c.getCity());
                ploc.setCountry(c.getCountry());
                ploc.setLatitude(c.getLatitude());
                ploc.setLongitude(c.getLongitude());
                ploc.setTimestamp(c.getTimestamp());
                temp.setLocation(ploc);

                DeviceInfo pdev = new DeviceInfo();
                pdev.setDeviceId(c.getDeviceId());
                pdev.setDeviceType(c.getDeviceType());
                temp.setDevice(pdev);

                temp.setCreatedAt(Instant.ofEpochMilli(c.getTimestamp()));
                previousTxnOpt = Optional.of(temp);

            } else {
                System.out.println("Redis miss. Loading from database");

                previousTxnOpt = transactionRepository
                        .findTopBySenderIdAndStatusOrderByCreatedAtDesc(sender.getId(),"SUCCESS");

                previousTxnOpt.ifPresent(prev -> {
                    redisCacheService.saveLastTransaction(
                            sender.getId(),
                            new LastTransactionCache(
                                    prev.getLocation().getCity(),
                                    prev.getLocation().getCountry(),
                                    prev.getLocation().getLatitude(),
                                    prev.getLocation().getLongitude(),
                                    prev.getLocation().getTimestamp(),
                                    prev.getDevice().getDeviceId(),
                                    prev.getDevice().getDeviceType()
                            )
                    );
                    System.out.println("Previous transaction cached in Redis");
                });
            }

        } catch (Exception e) {
            System.out.println("Redis error. Falling back to database");
            previousTxnOpt = transactionRepository
                    .findTopBySenderIdAndStatusOrderByCreatedAtDesc(sender.getId(),"SUCCESS");
        }

        System.out.println("\nRunning composite risk engine...");

        CompositeRiskEvaluationResult composite =
                compositeEngine.evaluateRisk(txn, previousTxnOpt);

        System.out.println("Composite score: " + composite.getRiskScore());
        System.out.println("Composite decision: " + composite.getDecision());

        if (PolicyAction.BLOCK == composite.getDecision()) {

            txn.setStatus("BLOCKED");
            transactionRepository.save(txn);

            System.out.println("Transaction blocked by composite engine");

            return new TransactionResponse(
                    txnId,
                    "BLOCKED",
                    composite.getRiskScore(),
                    "Blocked by composite risk engine",
                    composite.getReasons()
            );
        }

        System.out.println("\nRunning micro transaction fraud checks...");

        boolean isMicroTx = txn.getAmount() < 500;

        String microKey = "user:micro_tx:2min:" + sender.getId();

        Long microTxCount = 0L;

        try {

            if (isMicroTx) {
                microTxCount = redisTemplate.opsForValue().increment(microKey);
                redisTemplate.expire(microKey,2, TimeUnit.MINUTES);
            }

        } catch (Exception e){
            System.out.println("Redis micro fraud feature error");
        }

        System.out.println("MicroTxCount: " + microTxCount);

        // -----------------------------
        // MICRO TRANSACTION FRAUD STAGES
        // -----------------------------

        // Stage 1 : Suspicious Pattern
        if(microTxCount >= 5){
            System.out.println("⚠ Suspicious micro transaction pattern detected (3 micro tx within 2 minutes)");
        }

        // Stage 2 : Card Testing Attack (BLOCK)
        if(microTxCount >= 8){

            System.out.println("❌ CARD TESTING ATTACK DETECTED (6 micro tx within 2 minutes)");

            txn.setStatus("BLOCKED");
            transactionRepository.save(txn);

            return new TransactionResponse(
                    txnId,
                    "BLOCKED",
                    0.98,
                    "Blocked due to micro transaction fraud pattern",
                    List.of("MICRO_TX_BURST_DETECTED")
            );
        }

        System.out.println("\nComposite safe. Running ML engine...");

        long txnCount = transactionRepository.countBySenderId(sender.getId());

        MlRiskRequest mlRequest = featureAssembler.buildMlRiskRequest(
                txn,
                txnId,
                sender,
                receiver,
                sender.getCurrentBalance(),
                receiver.getCurrentBalance(),
                txnCount,
                previousTxnOpt
        );

        RiskEvaluationResponse mlResponse = mlClient.evaluateRisk(mlRequest);

        System.out.println("ML score: " + mlResponse.getRiskScore());
        System.out.println("ML decision: " + mlResponse.getDecision());

        RiskInfo risk = new RiskInfo();
        risk.setRiskScore(mlResponse.getRiskScore());
        risk.setDecision(mlResponse.getDecision());
        risk.setReasons(mlResponse.getReasons());

        txn.setRisk(risk);
        txn.setStatus(mlResponse.getDecision());

        transactionRepository.save(txn);

        if ("SUCCESS".equals(txn.getStatus())) {

            System.out.println("\nUpdating ledger");

            long newSenderBalance = sender.getCurrentBalance() - req.getAmount();
            long newReceiverBalance = receiver.getCurrentBalance() + req.getAmount();

            ledgerService.createLedgerEntry(txnId, sender.getId(),"DEBIT",req.getAmount(),newSenderBalance);
            ledgerService.createLedgerEntry(txnId, receiver.getId(),"CREDIT",req.getAmount(),newReceiverBalance);

            sender.setCurrentBalance(newSenderBalance);
            receiver.setCurrentBalance(newReceiverBalance);

            userRepository.save(sender);
            userRepository.save(receiver);

            System.out.println("Ledger updated");
        }

        redisCacheService.saveLastTransaction(
                sender.getId(),
                new LastTransactionCache(
                        loc.getCity(),
                        loc.getCountry(),
                        loc.getLatitude(),
                        loc.getLongitude(),
                        loc.getTimestamp(),
                        dev.getDeviceId(),
                        dev.getDeviceType()
                )
        );

        System.out.println("Redis cache updated");

        try {
            fraudEventProducer.sendFraudEvent(
                    new FraudEvent(
                            txnId,
                            sender.getId(),
                            receiver.getId(),
                            txn.getAmount(),
                            txn.getStatus(),
                            risk.getRiskScore(),
                            txn.getCreatedAt(),
                            loc.getCity()
                    )
            );
            System.out.println("Kafka event published");
        } catch (Exception e) {
            System.out.println("Kafka publish failed");
        }

        System.out.println("================ TRANSACTION END =================\n");

        return new TransactionResponse(
                txnId,
                txn.getStatus(),
                risk.getRiskScore(),
                "Transaction " + txn.getStatus(),
                risk.getReasons()
        );
    }

    @Transactional
    public TransactionResponse overrideFlaggedTransaction(String transactionId) {

        System.out.println("DEBUG: Override request received for TxnId = " + transactionId);

        TransactionEntity txn = transactionRepository.findById(transactionId)
                .orElseThrow(() -> new RuntimeException("Transaction not found"));

        String currentStatus = txn.getStatus() != null
                ? txn.getStatus().trim().toUpperCase()
                : "";

        System.out.println("DEBUG: Current Transaction Status = " + currentStatus);

        // ✅ Prevent duplicate execution
        if ("SUCCESS".equals(currentStatus)) {
            throw new RuntimeException("Transaction already processed");
        }

        // ✅ Allow only FLAGGED / BLOCKED
        if (!"FLAGGED".equals(currentStatus) && !"BLOCKED".equals(currentStatus)) {
            throw new RuntimeException(
                    "Only FLAGGED or BLOCKED transactions can be overridden. Current Status = " + currentStatus
            );
        }

        UserEntity sender = userRepository.findById(txn.getSenderId())
                .orElseThrow(() -> new RuntimeException("Sender not found"));

        UserEntity receiver = userRepository.findById(txn.getReceiverId())
                .orElseThrow(() -> new RuntimeException("Receiver not found"));

        long senderBalance = sender.getCurrentBalance();
        long receiverBalance = receiver.getCurrentBalance();

        // ✅ Balance check
        if (senderBalance < txn.getAmount()) {
            throw new RuntimeException("Insufficient balance during override");
        }

        // ✅ Update status BEFORE ledger (safer)
        txn.setStatus("SUCCESS");
        txn.setUpdatedAt(Instant.now());

        long newSenderBalance = senderBalance - txn.getAmount();
        long newReceiverBalance = receiverBalance + txn.getAmount();

        // ✅ Ledger entries
        ledgerService.createLedgerEntry(
                txn.getId(),
                sender.getId(),
                "DEBIT",
                txn.getAmount(),
                newSenderBalance
        );

        ledgerService.createLedgerEntry(
                txn.getId(),
                receiver.getId(),
                "CREDIT",
                txn.getAmount(),
                newReceiverBalance
        );

        // ✅ Update balances
        sender.setCurrentBalance(newSenderBalance);
        receiver.setCurrentBalance(newReceiverBalance);

        userRepository.save(sender);
        userRepository.save(receiver);
        transactionRepository.save(txn);

        // ✅ Safe location handling
        String city = txn.getLocation() != null
                ? txn.getLocation().getCity()
                : "UNKNOWN";

        double riskScore = txn.getRisk() != null
                ? txn.getRisk().getRiskScore()
                : 0.0;

        List<String> reasons = txn.getRisk() != null
                ? txn.getRisk().getReasons()
                : List.of();

        // ✅ Kafka event
        FraudEvent event = new FraudEvent(
                txn.getId(),
                sender.getId(),
                receiver.getId(),
                txn.getAmount(),
                "SUCCESS",
                riskScore,
                txn.getCreatedAt(),
                city
        );

        fraudEventProducer.sendFraudEvent(event);

        System.out.println("DEBUG: Override completed successfully");

        String approvalMsg =
                "BLOCKED".equals(currentStatus)
                        ? "Transaction approved after biometric verification"
                        : "Transaction approved after user confirmation";

        return new TransactionResponse(
                txn.getId(),
                "SUCCESS",
                riskScore,
                approvalMsg,
                reasons
        );
    }

    public void approveTransactions(List<String> transactionIds, String reason, String note) {

        for (String txnId : transactionIds) {

            // 🔍 Fetch transaction
            TransactionEntity txn = transactionRepository
                    .findById(txnId)
                    .orElseThrow(() -> new RuntimeException("Transaction not found"));

            // 🟡 Only process BLOCKED or FLAGGED
            if (!"BLOCKED".equalsIgnoreCase(txn.getStatus()) &&
                    !"FLAGGED".equalsIgnoreCase(txn.getStatus())) {
                continue;
            }

            try {
                // 🔥 Re-execute transaction
                TransactionResponse response =
                        overrideFlaggedTransaction(txnId);

                System.out.println("✅ Approved & processed: " + txnId);

            } catch (Exception e) {

                System.out.println("❌ Approval failed: " + txnId);

                // Optional: mark as failed
                txn.setStatus("FAILED");
                transactionRepository.save(txn);
            }
        }
    }

}