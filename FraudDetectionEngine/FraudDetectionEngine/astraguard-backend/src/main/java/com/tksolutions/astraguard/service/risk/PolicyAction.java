package com.tksolutions.astraguard.service.risk;

/**
 * Canonical decision values produced by the composite rule engine.
 * Using an enum eliminates the "BLOCK" vs "BLOCKED" string mismatch bug.
 */
public enum PolicyAction {
    ALLOW,
    STEP_UP_AUTH,
    BLOCK
}
