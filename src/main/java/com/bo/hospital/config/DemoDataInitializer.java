package com.bo.hospital.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.core.io.FileSystemResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.stereotype.Component;

import javax.sql.DataSource;
import java.sql.Connection;

@Component
@ConditionalOnProperty(name = "hospital.demo.seed-on-startup", havingValue = "true")
public class DemoDataInitializer implements ApplicationRunner {
    private static final Logger LOGGER = LoggerFactory.getLogger(DemoDataInitializer.class);
    private static final String DEMO_PASSWORD_HASH = "3d7dd7b26500bd0595573b651d0080fd";

    private final DataSource dataSource;
    private final JdbcTemplate jdbcTemplate;

    public DemoDataInitializer(DataSource dataSource, JdbcTemplate jdbcTemplate) {
        this.dataSource = dataSource;
        this.jdbcTemplate = jdbcTemplate;
    }

    @Override
    public void run(ApplicationArguments args) {
        try {
            Boolean demoAccounts = jdbcTemplate.queryForObject(
                    "SELECT EXISTS(SELECT 1 FROM doctor WHERE d_id = 1000 AND d_password = ?) "
                            + "AND EXISTS(SELECT 1 FROM patient WHERE p_id = 2000 AND p_password = ?)",
                    Boolean.class, DEMO_PASSWORD_HASH, DEMO_PASSWORD_HASH);
            if (!Boolean.TRUE.equals(demoAccounts)) {
                LOGGER.info("Skipping hospital demo data because the original demo accounts were not found.");
                return;
            }

            try (Connection connection = dataSource.getConnection()) {
                connection.setAutoCommit(false);
                try {
                    ScriptUtils.executeSqlScript(connection, new FileSystemResource("hospital_demo_data.sql"));
                    connection.commit();
                } catch (Exception failure) {
                    connection.rollback();
                    throw failure;
                }
            }
            LOGGER.info("Hospital demo data applied.");
        } catch (Exception failure) {
            LOGGER.warn("Could not apply hospital demo data.", failure);
        }
    }
}
