package com.tksolutions.astraguard.repository.fraud;

import org.springframework.data.mongodb.repository.MongoRepository;
import com.tksolutions.astraguard.model.entity.FraudReviewEntity;

import java.util.List;

public interface FraudReviewRepository
        extends MongoRepository<FraudReviewEntity, String> {

    List<FraudReviewEntity> findByTransactionIdIn(List<String> transactionIds);
}