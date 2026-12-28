package com.tksolutions.astraguard.model.entity;

import java.time.Instant;

public class SystemInfo {

    private Instant copiedFromLedgerAt;

    public Instant getCopiedFromLedgerAt() {
        return copiedFromLedgerAt;
    }

    public void setCopiedFromLedgerAt(Instant copiedFromLedgerAt) {
        this.copiedFromLedgerAt = copiedFromLedgerAt;
    }
}