package com.bo.hospital.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.core.io.FileSystemResource;
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.stereotype.Component;

import javax.sql.DataSource;
import java.sql.Connection;

@Component
@ConditionalOnProperty(name = "hospital.demo.seed-on-startup", havingValue = "true")
public class DemoDataInitializer implements ApplicationRunner {
    private static final Logger LOGGER = LoggerFactory.getLogger(DemoDataInitializer.class);
    private final DataSource dataSource;

    public DemoDataInitializer(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    @Override
    public void run(ApplicationArguments args) {
        try (Connection connection = dataSource.getConnection()) {
            connection.setAutoCommit(false);
            try {
                ScriptUtils.executeSqlScript(connection, new FileSystemResource("hospital_demo_data.sql"));
                connection.commit();
            } catch (Exception failure) {
                connection.rollback();
                throw failure;
            }
            LOGGER.info("Test records added to the configured hospital database.");
        } catch (Exception failure) {
            LOGGER.warn("Could not add test records to the configured hospital database.", failure);
        }
    }
}
