package com.tksolutions.astraguard.kafka;

import com.tksolutions.astraguard.events.FraudEvent;
import com.tksolutions.astraguard.service.SmsService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Service;

@Slf4j
@Service
public class SmsAlertConsumer {

    private final SmsService smsService;

    public SmsAlertConsumer(SmsService smsService) {
        this.smsService = smsService;
    }

    @KafkaListener(
            topics = "fraud-events",
            groupId = "sms-alert-group"
    )
    public void consumeForSms(FraudEvent event) {

        log.info("📩 SMS Consumer received event for Txn {}", event.getTransactionId());

        String message =
                "Transaction Alert 🚨\n" +
                        "Amount: ₹" + event.getAmount() + "\n" +
                        "Status: " + event.getStatus() + "\n" +
                        "Risk: " + event.getRiskScore() +
                "If not you then plese info bank Mob : 7720054341";
        try{
            smsService.sendSms("+918421497761", message);
        }
        catch (Exception e) {
            System.out.println("SMS failed but event acknowledged to avoid retry loop");
        }

        log.info(" SMS sent successfully");
    }
}