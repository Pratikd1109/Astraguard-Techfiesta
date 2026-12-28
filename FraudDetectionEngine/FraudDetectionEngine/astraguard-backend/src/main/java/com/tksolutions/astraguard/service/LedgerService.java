package com.tksolutions.astraguard.service;

import com.tksolutions.astraguard.model.entity.postgres.LedgerEntryJpaEntity;
import com.tksolutions.astraguard.repository.postgres.LedgerEntryJpaRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.UUID;

@Service
public class LedgerService {

    private final LedgerEntryJpaRepository ledgerRepository;

    public LedgerService(LedgerEntryJpaRepository ledgerRepository) {
        this.ledgerRepository = ledgerRepository;
    }

    /**
     * Records a ledger entry (CREDIT / DEBIT)
     * This method is append-only and immutable by design.
     */
    @Transactional
    public LedgerEntryJpaEntity createLedgerEntry(
            String txnId,
            String userId,
            String type,        // CREDIT / DEBIT
            Long amount,
            Long balanceAfter
    ) {
        LedgerEntryJpaEntity entry = new LedgerEntryJpaEntity();

        entry.setId(UUID.randomUUID().toString());   // keeping String ID
        entry.setTxnId(txnId);
        entry.setUserId(userId);
        entry.setType(type);
        entry.setAmount(amount);
        entry.setBalanceAfter(balanceAfter);
        entry.setCreatedAt(Instant.now());

        return ledgerRepository.save(entry);
    }
}
