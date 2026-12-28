package com.tksolutions.astraguard.service.feature.impl;

import com.tksolutions.astraguard.dto.ml.MlRiskRequest;
import com.tksolutions.astraguard.exception.InvalidTransactionException;
import com.tksolutions.astraguard.model.entity.TransactionEntity;
import com.tksolutions.astraguard.model.entity.UserEntity;
import com.tksolutions.astraguard.service.feature.FeatureAssemblerService;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.Optional;

@Service
public class FeatureAssemblerServiceImpl implements FeatureAssemblerService {

    @Override
    public MlRiskRequest buildMlRiskRequest(
            TransactionEntity currentTxn,
            String transactionId,
            UserEntity sender,
            UserEntity receiver,
            long senderBalanceBefore,
            long receiverBalanceBefore,
            long totalTxnCount,
            Optional<TransactionEntity> lastTxn
    ) {

        MlRiskRequest ml = new MlRiskRequest();



        long step = 0;
        long prevStep = 0;

// ---------- CURRENT STEP ----------
        long currentTimestamp = currentTxn.getLocation().getTimestamp();

        LocalDateTime currentDateTime =
                Instant.ofEpochMilli(currentTimestamp)
                        .atZone(ZoneId.systemDefault())
                        .toLocalDateTime();

        step =
                ((currentDateTime.getDayOfMonth() - 1) * 24)
                        + currentDateTime.getHour();


// ---------- PREVIOUS STEP ----------
        if (lastTxn.isPresent()) {

            long previousTimestamp =
                    lastTxn.get().getLocation().getTimestamp();

            LocalDateTime prevDateTime =
                    Instant.ofEpochMilli(previousTimestamp)
                            .atZone(ZoneId.systemDefault())
                            .toLocalDateTime();

            prevStep =
                    ((prevDateTime.getDayOfMonth() - 1) * 24)
                            + prevDateTime.getHour();
        }

        ml.setStep(step);
        ml.setPrevStep(prevStep);


        // 2️⃣ FIXED transaction type mapping
        ml.setTypeToken(mapTransactionType(currentTxn.getTransactionType()));

        // 3️⃣ Amount (RAW)
        ml.setAmount(currentTxn.getAmount());

        // 4️⃣ Sender features
        ml.setNameOrigToken("TKN_USER_" + sender.getId());
        ml.setOldBalanceOrg(senderBalanceBefore);
        ml.setNewBalanceOrig(senderBalanceBefore - currentTxn.getAmount());

        // 5️⃣ Receiver features
        ml.setNameDestToken("TKN_DEST_" + receiver.getId());
        ml.setOldBalanceDest(receiverBalanceBefore);
        ml.setNewBalanceDest(receiverBalanceBefore + currentTxn.getAmount());

        //adding the transaction id also
        ml.setTransactionId(transactionId);


        return ml;
    }

    /**
     * ML-approved transaction type mapping
     */
    private String mapTransactionType(String rawType) {
        return switch (rawType.toUpperCase()) {
            case "PAYMENT"  -> "TYPE_TKN_01";
            case "TRANSFER" -> "TYPE_TKN_02";
            case "CASH_OUT" -> "TYPE_TKN_03";
            case "DEBIT"    -> "TYPE_TKN_04";
            case "CASH_IN"  -> "TYPE_TKN_05";
            default -> throw new InvalidTransactionException(
                    "Unsupported transaction type: " + rawType
                    + ". Allowed values: PAYMENT, TRANSFER, CASH_OUT, DEBIT, CASH_IN"
            );
        };
    }
}
