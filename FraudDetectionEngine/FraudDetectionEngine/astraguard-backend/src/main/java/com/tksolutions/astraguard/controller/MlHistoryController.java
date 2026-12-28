package com.tksolutions.astraguard.controller;

import com.tksolutions.astraguard.model.entity.TransactionEntity;
import com.tksolutions.astraguard.repository.TransactionRepository;
import com.tksolutions.astraguard.service.security.TokenService;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/ml")
public class MlHistoryController {

    private final TransactionRepository transactionRepository;
    private final TokenService tokenService;

    public MlHistoryController(TransactionRepository transactionRepository,
                               TokenService tokenService) {
        this.transactionRepository = transactionRepository;
        this.tokenService = tokenService;
    }

    @GetMapping("/transactions/{senderToken}")
    public List<TransactionEntity> getTransactionsForMl(
            @PathVariable String senderToken
    ) {

        String realSenderId = tokenService.extractSenderId(senderToken);

        return transactionRepository.findBySenderIdOrderByCreatedAtDesc(realSenderId);
    }
}