package com.tksolutions.astraguard.config;

import jakarta.persistence.EntityManagerFactory;
import org.flywaydb.core.Flyway;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.autoconfigure.domain.EntityScan;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.jdbc.DataSourceBuilder;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.DependsOn;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;
import org.springframework.orm.jpa.JpaTransactionManager;
import org.springframework.orm.jpa.LocalContainerEntityManagerFactoryBean;
import org.springframework.orm.jpa.vendor.HibernateJpaVendorAdapter;

import javax.sql.DataSource;
import java.util.HashMap;
import java.util.Map;

@Configuration
@EnableJpaRepositories(
        basePackages = "com.tksolutions.astraguard.repository.postgres",
        entityManagerFactoryRef = "postgresEntityManagerFactory",
        transactionManagerRef = "postgresTransactionManager"
)
@EntityScan(basePackages = "com.tksolutions.astraguard.model.entity.postgres")
public class PostgresJpaConfig {

    // ── DataSource ────────────────────────────────────────────────────────────
    // Reads jdbc-url / username / password from application.yml under
    // spring.datasource.postgres.*
    // To switch databases: change those three lines in application.yml only.
    // ─────────────────────────────────────────────────────────────────────────
    @Bean(name = "postgresDataSource")
    @ConfigurationProperties(prefix = "spring.datasource.postgres")
    public DataSource postgresDataSource() {
        return DataSourceBuilder.create().build();
    }

    // ── Flyway migration ──────────────────────────────────────────────────────
    // Runs all scripts in src/main/resources/db/migration on startup.
    // Creates tables that don't exist yet; skips scripts already applied.
    // The EntityManagerFactory depends on this bean so Hibernate sees the
    // schema before it validates or uses it.
    // ─────────────────────────────────────────────────────────────────────────
    @Bean(name = "flywayMigration")
    public Flyway flywayMigration(
            @Qualifier("postgresDataSource") DataSource dataSource
    ) {
        Flyway flyway = Flyway.configure()
                .dataSource(dataSource)
                .locations("classpath:db/migration")
                .baselineOnMigrate(true)   // safe first-run even if DB already has tables
                .load();
        flyway.migrate();
        return flyway;
    }

    // ── EntityManagerFactory ─────────────────────────────────────────────────
    // DependsOn flywayMigration ensures tables exist before Hibernate starts.
    // ddl-auto is "none" — Flyway owns the schema, Hibernate only reads/writes.
    // ─────────────────────────────────────────────────────────────────────────
    @Bean(name = "postgresEntityManagerFactory")
    @DependsOn("flywayMigration")
    public LocalContainerEntityManagerFactoryBean postgresEntityManagerFactory(
            @Qualifier("postgresDataSource") DataSource dataSource
    ) {
        LocalContainerEntityManagerFactoryBean emf =
                new LocalContainerEntityManagerFactoryBean();
        emf.setDataSource(dataSource);
        emf.setPackagesToScan("com.tksolutions.astraguard.model.entity.postgres");

        HibernateJpaVendorAdapter adapter = new HibernateJpaVendorAdapter();
        emf.setJpaVendorAdapter(adapter);

        Map<String, Object> props = new HashMap<>();
        // "none" — Flyway manages the schema; Hibernate never touches DDL.
        props.put("hibernate.hbm2ddl.auto", "none");
        props.put("hibernate.dialect", "org.hibernate.dialect.PostgreSQLDialect");
        emf.setJpaPropertyMap(props);

        return emf;
    }

    // ── TransactionManager ────────────────────────────────────────────────────
    @Bean(name = "postgresTransactionManager")
    public JpaTransactionManager postgresTransactionManager(
            @Qualifier("postgresEntityManagerFactory") EntityManagerFactory emf
    ) {
        return new JpaTransactionManager(emf);
    }
}
