package com.itops.manager.config;

import com.itops.manager.service.NotificationService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Zamanlanmış işler (günlük bildirim üretimi). app.scheduling.enabled=false ile kapatılabilir
 * (test profilinde kapalı: testler gerçek zamanlayıcıya bağlı olmasın).
 */
@Configuration
@EnableScheduling
@ConditionalOnProperty(name = "app.scheduling.enabled", havingValue = "true", matchIfMissing = true)
public class SchedulingConfig {

    private static final Logger log = LoggerFactory.getLogger(SchedulingConfig.class);

    private final NotificationService notifications;

    public SchedulingConfig(NotificationService notifications) {
        this.notifications = notifications;
    }

    /**
     * Ücretsiz bulut sunucusu 07.00'de uyuyor olabilir; bu yüzden açılınca da denenir. Günde bir kez kuralı servistedir.
     * Hata yutulur: hatırlatma üretilemedi diye sunucu kapanmamalıdır; sonraki açılışta veya 07.00'de yeniden denenir.
     */
    @EventListener(ApplicationReadyEvent.class)
    public void generateOnStartup() {
        try {
            notifications.generateDaily();
        } catch (RuntimeException e) {
            log.error("Acilista bildirim uretilemedi", e);
        }
    }
}
