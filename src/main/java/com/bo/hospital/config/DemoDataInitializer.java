package com.bo.hospital.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.core.io.FileSystemResource;
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import javax.sql.DataSource;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.ZonedDateTime;

@Component
@EnableScheduling
@ConditionalOnProperty(name = "hospital.demo.seed-on-startup", havingValue = "true")
public class DemoDataInitializer implements ApplicationRunner {
    private static final Logger LOGGER = LoggerFactory.getLogger(DemoDataInitializer.class);
    private static final String ZONE = "Pacific/Auckland";
    private static final LocalTime RESET_TIME = LocalTime.of(3, 0);
    private static final String[] FIXTURE_TABLES = {
            "admini", "doctor", "patient", "arrange", "bed", "orders", "drug", "checks"
    };
    private final DataSource dataSource;

    public DemoDataInitializer(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    @Override
    public void run(ApplicationArguments args) {
        restoreIfDue();
    }

    @Scheduled(cron = "0 */10 * * * *", zone = ZONE)
    public void restoreIfDue() {
        ZonedDateTime now = ZonedDateTime.now(ZoneId.of(ZONE));
        LocalDate resetDate = now.toLocalDate();
        if (now.toLocalTime().isBefore(RESET_TIME)) {
            resetDate = resetDate.minusDays(1);
        }

        try (Connection connection = dataSource.getConnection()) {
            if (!hasRow(connection, "SELECT 1 WHERE GET_LOCK('hospital_demo_reset', 0) = 1")) {
                return;
            }

            try {
                restoreFixtures(connection, Date.valueOf(resetDate));
            } finally {
                try (Statement statement = connection.createStatement()) {
                    statement.execute("DO RELEASE_LOCK('hospital_demo_reset')");
                }
            }
        } catch (Exception failure) {
            LOGGER.warn("Could not restore hospital test records. The next scheduled check will retry.", failure);
        }
    }

    private void restoreFixtures(Connection connection, Date resetDate) throws SQLException {
        try (Statement statement = connection.createStatement()) {
            statement.executeUpdate("CREATE TABLE IF NOT EXISTS hospital_demo_reset_log "
                    + "(reset_date DATE PRIMARY KEY) ENGINE=InnoDB");
        }
        try (PreparedStatement statement = connection.prepareStatement(
                "SELECT 1 FROM hospital_demo_reset_log WHERE reset_date = ?")) {
            statement.setDate(1, resetDate);
            try (ResultSet result = statement.executeQuery()) {
                if (result.next()) {
                    return;
                }
            }
        }

        for (String table : FIXTURE_TABLES) {
            try (ResultSet column = connection.getMetaData().getColumns(
                    connection.getCatalog(), null, table, "demo_fixture")) {
                if (column.next()) {
                    continue;
                }
            }
            try (Statement statement = connection.createStatement()) {
                statement.executeUpdate("ALTER TABLE " + table
                        + " ADD COLUMN demo_fixture BOOLEAN NOT NULL DEFAULT FALSE, ALGORITHM=INSTANT");
            }
        }

        connection.setAutoCommit(false);
        try (PreparedStatement date = connection.prepareStatement("SET @demo_today = ?");
             PreparedStatement log = connection.prepareStatement(
                     "INSERT INTO hospital_demo_reset_log (reset_date) VALUES (?)")) {
            date.setDate(1, resetDate);
            date.executeUpdate();
            ScriptUtils.executeSqlScript(connection, new FileSystemResource("hospital_demo_data.sql"));
            log.setDate(1, resetDate);
            log.executeUpdate();
            connection.commit();
        } catch (RuntimeException | SQLException failure) {
            connection.rollback();
            throw failure;
        } finally {
            connection.setAutoCommit(true);
        }
        LOGGER.info("Restored hospital test records for {}.", resetDate);
    }

    private boolean hasRow(Connection connection, String sql) throws SQLException {
        try (Statement statement = connection.createStatement();
             ResultSet result = statement.executeQuery(sql)) {
            return result.next();
        }
    }
}
