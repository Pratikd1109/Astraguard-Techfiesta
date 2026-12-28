package com.tksolutions.astraguard.model.entity;

//import ch.qos.logback.core.util.SystemInfo;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;
import org.springframework.data.mongodb.core.mapping.Field;

@AllArgsConstructor
@NoArgsConstructor
@Data
@Document(collection = "fraud_reviews")
public class FraudReviewEntity {

    @Id
    private String id;

    @Field("transaction_id")
    private String transactionId;

    private TransactionEntity snapshot;

    private Review review;

    private SystemInfo system;

    // getters & setters

    public TransactionEntity getSnapshot() {
        return snapshot;
    }

    public void setSnapshot(TransactionEntity snapshot) {
        this.snapshot = snapshot;
    }

    public String getTransactionId() {
        return transactionId;
    }

    public void setTransactionId(String transaction_id) {
        this.transactionId = transaction_id;
    }

    public String getId() {
        return id;
    }

    public void setId(String id) {
        this.id = id;
    }

    public Review getReview() {
        return review;
    }

    public void setReview(Review review) {
        this.review = review;
    }

    public SystemInfo getSystem() {
        return system;
    }

    public void setSystem(SystemInfo system) {
        this.system = system;
    }
}