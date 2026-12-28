package com.tksolutions.astraguard.service.cache;

import com.tksolutions.astraguard.cache.LastTransactionCache;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.util.Optional;

@Service
public class RedisCacheService {

    private final RedisTemplate<String, Object> redisTemplate;

    public RedisCacheService(RedisTemplate<String, Object> redisTemplate) {
        this.redisTemplate = redisTemplate;
    }

    private String getLastTxnKey(String userId) {
        return "last_txn:" + userId;
    }

    public Optional<LastTransactionCache> getLastTransaction(String userId) {
        try {
            Object value = redisTemplate.opsForValue().get(getLastTxnKey(userId));
            if (value != null) {
                return Optional.of((LastTransactionCache) value);
            }
        } catch (Exception e) {
            System.out.println("⚠ Redis unavailable while reading last_txn. Falling back to DB.");
        }
        return Optional.empty();
    }

    public void saveLastTransaction(String userId, LastTransactionCache cache) {
        try {
            redisTemplate.opsForValue().set(
                    getLastTxnKey(userId),
                    cache,
                    Duration.ofMinutes(10) // TTL
            );
        } catch (Exception e) {
            System.out.println("⚠ Redis unavailable while saving last_txn.");
        }
    }
}