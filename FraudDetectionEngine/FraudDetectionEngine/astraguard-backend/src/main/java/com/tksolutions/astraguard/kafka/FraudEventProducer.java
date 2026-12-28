package com.tksolutions.astraguard.kafka;

import com.tksolutions.astraguard.events.FraudEvent;
import lombok.RequiredArgsConstructor;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class FraudEventProducer {

    private final KafkaTemplate<String, FraudEvent> kafkaTemplate;

    private static final String TOPIC = "fraud-events";

    public void sendFraudEvent(FraudEvent event) {
        kafkaTemplate.send(TOPIC, event);
    }
}
