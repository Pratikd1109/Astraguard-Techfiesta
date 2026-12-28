package com.tksolutions.astraguard.kafka;

import com.tksolutions.astraguard.events.FraudEvent;
import com.tksolutions.astraguard.service.FraudWebSocketService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Service;

@Slf4j
@Service
public class FraudEventConsumer {

    private final FraudWebSocketService fraudWebSocketService;

    public FraudEventConsumer(FraudWebSocketService fraudWebSocketService) {
        this.fraudWebSocketService = fraudWebSocketService;
    }

    @KafkaListener(
            topics = "fraud-events",
            groupId = "astraguard-group"
    )
    public void consume(FraudEvent event) {

        log.info("📥 Received Fraud Event from Kafka");
        log.info("TransactionId: {}", event.getTransactionId());
        log.info("SenderId: {}", event.getSenderId());
        log.info("Amount: {}", event.getAmount());
        log.info("RiskScore: {}", event.getRiskScore());
        log.info("Status: {}", event.getStatus());
        log.info("Location: {}", event.getLocation());

        if ("FLAGGED".equalsIgnoreCase(event.getStatus())) {
            log.warn("🚨 FLAGGED TRANSACTION DETECTED!");
        }

        if ("BLOCKED".equalsIgnoreCase(event.getStatus())) {
            log.error("⛔ BLOCKED TRANSACTION DETECTED!");
        }

        // 🔥 BROADCAST TO WEBSOCKET CLIENTS
        fraudWebSocketService.broadcastFraudEvent(event);

        log.info("📡 Event pushed to WebSocket clients");
        log.info("--------------------------------------------------");
    }
}