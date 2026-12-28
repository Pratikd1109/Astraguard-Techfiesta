package com.tksolutions.astraguard.service;

import com.tksolutions.astraguard.dto.RiskEvaluationResponse;
import com.tksolutions.astraguard.dto.ml.MlRiskRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.reactive.function.client.WebClient;
import org.springframework.web.reactive.function.client.WebClientResponseException;

import java.time.Duration;
import java.util.List;

@Service
public class RiskEngineClientService {

    private final WebClient webClient;
    private final String mlBaseUrl;
    private final String evaluatePath;

    // If the ML service does not respond within this window the call
    // times out and the transaction falls back to ALLOW so the demo
    // keeps working even when the scorer is temporarily unreachable.
    private static final Duration REACTIVE_TIMEOUT = Duration.ofSeconds(5);

    public RiskEngineClientService(
            WebClient webClient,
            @Value("${ml.base-url}") String mlBaseUrl,
            @Value("${ml.evaluate-path}") String evaluatePath
    ) {
        this.webClient = webClient;
        this.mlBaseUrl = mlBaseUrl;
        this.evaluatePath = evaluatePath;
    }

    public RiskEvaluationResponse evaluateRisk(MlRiskRequest request) {

        try {
            RiskEvaluationResponse response = webClient.post()
                    .uri(mlBaseUrl + evaluatePath)
                    .bodyValue(request)
                    .retrieve()
                    .bodyToMono(RiskEvaluationResponse.class)
                    .timeout(REACTIVE_TIMEOUT)   // hard deadline on the reactive chain
                    .block();

            if (response == null) {
                System.out.println("⚠ ML service returned null — using safe fallback");
                return safeFallback("ML service returned empty response");
            }

            return response;

        } catch (WebClientResponseException ex) {
            // ML service responded with an HTTP error (4xx / 5xx)
            System.out.println("⚠ ML service HTTP error " + ex.getStatusCode()
                    + ": " + ex.getResponseBodyAsString());
            return safeFallback("ML service HTTP error: " + ex.getStatusCode());

        } catch (Exception ex) {
            // Covers timeout (TimeoutException), connection refused, etc.
            System.out.println("⚠ ML service unavailable (" + ex.getClass().getSimpleName()
                    + "): " + ex.getMessage() + " — using safe fallback");
            return safeFallback("ML service unavailable: " + ex.getMessage());
        }
    }

    /**
     * Returns a low-risk ALLOW response so the transaction pipeline
     * can continue when the ML scorer is temporarily unreachable.
     * The reason code is stored on the transaction so it is visible
     * in the dashboard if needed.
     */
    private RiskEvaluationResponse safeFallback(String reason) {
        RiskEvaluationResponse fallback = new RiskEvaluationResponse();
        fallback.setRiskScore(0.0);
        fallback.setDecision("SUCCESS");
        fallback.setReasons(List.of("ML_SERVICE_UNAVAILABLE", reason));
        return fallback;
    }
}
