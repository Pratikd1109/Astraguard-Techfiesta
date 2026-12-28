package com.tksolutions.astraguard.service;

import com.tksolutions.astraguard.events.FraudEvent;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Service;

@Service
public class FraudWebSocketService {

    private final SimpMessagingTemplate messagingTemplate;

    public FraudWebSocketService(SimpMessagingTemplate messagingTemplate) {
        this.messagingTemplate = messagingTemplate;
    }

    public void broadcastFraudEvent(FraudEvent event) {

        System.out.println("📡 Broadcasting fraud event via WebSocket");

        messagingTemplate.convertAndSend(
                "/topic/fraud-events",
                event
        );
    }
}