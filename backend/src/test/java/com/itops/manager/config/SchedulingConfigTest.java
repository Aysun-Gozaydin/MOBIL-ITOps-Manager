package com.itops.manager.config;

import com.itops.manager.service.NotificationService;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataAccessResourceFailureException;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** Sunucu açılınca günlük bildirim üretimi (FR-41, FR-45). */
class SchedulingConfigTest {

    private final NotificationService notifications = mock(NotificationService.class);
    private final SchedulingConfig config = new SchedulingConfig(notifications);

    @Test
    void startupTriggersDailyGeneration() {
        config.generateOnStartup();
        verify(notifications).generateDaily();
    }

    @Test
    void failedGenerationDoesNotStopTheServer() {
        when(notifications.generateDaily()).thenThrow(new DataAccessResourceFailureException("veritabanı yok"));
        assertThatCode(config::generateOnStartup).doesNotThrowAnyException();
    }
}
