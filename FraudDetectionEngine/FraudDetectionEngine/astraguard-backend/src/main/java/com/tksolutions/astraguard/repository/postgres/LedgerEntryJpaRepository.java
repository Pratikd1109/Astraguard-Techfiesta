//package com.tksolutions.astraguard.repository.postgres;
//
//import com.tksolutions.astraguard.model.entity.postgres.LedgerEntryJpaEntity;
//import org.springframework.data.jpa.repository.JpaRepository;
//
//import java.util.Optional;
//
//public interface LedgerEntryJpaRepository
//        extends JpaRepository<LedgerEntryJpaEntity, String> {
//    Optional<LedgerEntryJpaEntity>
//    findTopByUserIdOrderByCreatedAtDesc(String userId);
//
//}
package com.tksolutions.astraguard.repository.postgres;

import com.tksolutions.astraguard.model.entity.postgres.LedgerEntryJpaEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface LedgerEntryJpaRepository
        extends JpaRepository<LedgerEntryJpaEntity, String> {

    Optional<LedgerEntryJpaEntity>
    findTopByUserIdOrderByCreatedAtDesc(String userId);
}