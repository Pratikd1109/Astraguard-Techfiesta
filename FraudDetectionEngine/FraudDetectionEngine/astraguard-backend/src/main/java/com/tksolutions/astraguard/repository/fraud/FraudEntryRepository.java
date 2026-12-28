//package com.tksolutions.astraguard.repository.fraud;
//
//import org.springframework.data.mongodb.repository.MongoRepository;
//import org.springframework.data.mongodb.repository.Query;
//
//import java.util.Map;
//import java.util.Optional;
//
//public interface FraudEntryRepository extends MongoRepository<Map, String> {
//
//    @Query("{ 'transaction_token': ?0 }")
//    Optional<Map> findByTransactionToken(String transactionToken);
//}

package com.tksolutions.astraguard.repository.fraud;

import com.tksolutions.astraguard.model.entity.fraud.FraudReviewExplain;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.data.mongodb.repository.Query;

import java.util.Optional;
public interface FraudEntryRepository
        extends MongoRepository<FraudReviewExplain, String> {
    @Query("{ 'transaction_token' : ?0 }")
    Optional<FraudReviewExplain> findByTransactionToken(String transactionToken);
}