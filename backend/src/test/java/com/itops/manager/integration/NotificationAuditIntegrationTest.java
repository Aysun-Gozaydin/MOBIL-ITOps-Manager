package com.itops.manager.integration;

import com.itops.manager.config.SchedulingConfig;
import com.itops.manager.service.NotificationService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationContext;

import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.http.MediaType.APPLICATION_JSON;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Faz 6: bildirim merkezi, zamanlı üretim fonksiyonu, denetim kayıtları ve yeni audit yazımları. */
class NotificationAuditIntegrationTest extends IntegrationTestBase {

    @Autowired NotificationService notifications;
    @Autowired ApplicationContext context;

    @Test
    void notificationsArePersonalAndCanBeMarkedRead() throws Exception {
        int asset = newAsset("NT-1");
        as(it, post("/api/v1/assignments"), "{\"assetId\":" + asset + ",\"employeeId\":" + empA + "}").andExpect(status().isCreated());
        as(userA, get("/api/v1/notifications/unread-count")).andExpect(jsonPath("$.unread").value(1));
        long id = read(as(userA, get("/api/v1/notifications?unread=true")).andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].notificationType").value("ASSET_ASSIGNED"))).get("content").get(0).get("notificationId").asLong();
        // başka kullanıcı okunmuş yapamaz (varlığı da gizli: 404)
        as(userB, patch("/api/v1/notifications/" + id + "/read")).andExpect(status().isNotFound());
        as(userB, get("/api/v1/notifications")).andExpect(jsonPath("$.totalElements").value(0));
        as(userA, patch("/api/v1/notifications/" + id + "/read")).andExpect(status().isOk()).andExpect(jsonPath("$.unread").value(0));
        as(userA, post("/api/v1/notifications/read-all")).andExpect(status().isOk());
        assertThat(jdbc.queryForObject("SELECT is_read FROM notifications WHERE notification_id = ?", Boolean.class, id)).isTrue();
    }

    // ------------------------------------------------------------------ bildirim silme (FR-44)

    /** Çalışana cihaz zimmetler (trigger ASSET_ASSIGNED bildirimi üretir) ve o bildirimin numarasını döner. */
    private long assignmentNotification(String tag, int employeeId, String token) throws Exception {
        as(it, post("/api/v1/assignments"), "{\"assetId\":" + newAsset(tag) + ",\"employeeId\":" + employeeId + "}")
                .andExpect(status().isCreated());
        return read(as(token, get("/api/v1/notifications?type=ASSET_ASSIGNED"))).get("content").get(0)
                .get("notificationId").asLong();
    }

    private boolean notificationExists(long id) {
        return jdbc.queryForObject("SELECT count(*) FROM notifications WHERE notification_id = ?", Long.class, id) == 1;
    }

    @Test
    void recipientDeletesOwnNotification() throws Exception {
        long id = assignmentNotification("ND-1", empA, userA);
        as(userA, delete("/api/v1/notifications/" + id)).andExpect(status().isNoContent());
        assertThat(notificationExists(id)).isFalse();
        as(userA, get("/api/v1/notifications")).andExpect(jsonPath("$.totalElements").value(0));
        as(userA, get("/api/v1/notifications/unread-count")).andExpect(jsonPath("$.unread").value(0));
        as(userA, delete("/api/v1/notifications/" + id)).andExpect(status().isNotFound());   // ikinci silme
    }

    @Test
    void othersCannotDeleteNotificationEvenAdmin() throws Exception {
        long id = assignmentNotification("ND-2", empA, userA);
        // Başkasının bildirimi ile hiç olmayan bildirim aynı cevabı alır (varlığı gizlenir)
        as(userB, delete("/api/v1/notifications/" + id)).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.message").value("Bildirim bulunamadı: " + id));
        as(it, delete("/api/v1/notifications/" + id)).andExpect(status().isNotFound());
        as(admin, delete("/api/v1/notifications/" + id)).andExpect(status().isNotFound());
        as(userA, delete("/api/v1/notifications/999999999")).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.message").value("Bildirim bulunamadı: 999999999"));
        mvc.perform(delete("/api/v1/notifications/" + id)).andExpect(status().isUnauthorized());
        assertThat(notificationExists(id)).isTrue();
    }

    @Test
    void deletedReminderIsRecreatedWhileStillDue() throws Exception {
        as(admin, post("/api/v1/assets"), "{\"assetTag\":\"ND-3\",\"categoryId\":" + categoryId + ",\"brand\":\"A\",\"model\":\"B\","
                + "\"warrantyStartDate\":\"2024-01-01\",\"warrantyEndDate\":\"" + java.time.LocalDate.now().plusDays(20) + "\"}")
                .andExpect(status().isCreated());
        as(admin, post("/api/v1/notifications/generate")).andExpect(status().isOk());
        long id = read(as(it, get("/api/v1/notifications?type=WARRANTY_EXPIRING"))).get("content").get(0)
                .get("notificationId").asLong();
        as(it, delete("/api/v1/notifications/" + id)).andExpect(status().isNoContent());
        as(admin, post("/api/v1/notifications/generate")).andExpect(jsonPath("$.created").value(1));
        as(it, get("/api/v1/notifications?type=WARRANTY_EXPIRING")).andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].assetTag").value("ND-3"));
    }

    @Test
    void generateDueIsAdminOnlyAndIdempotent() throws Exception {
        as(admin, post("/api/v1/assets"), "{\"assetTag\":\"NT-2\",\"categoryId\":" + categoryId + ",\"brand\":\"A\",\"model\":\"B\","
                + "\"warrantyStartDate\":\"2024-01-01\",\"warrantyEndDate\":\"" + java.time.LocalDate.now().plusDays(20) + "\"}")
                .andExpect(status().isCreated());
        as(it, post("/api/v1/notifications/generate")).andExpect(status().isForbidden());
        as(userA, post("/api/v1/notifications/generate")).andExpect(status().isForbidden());
        int first = read(as(admin, post("/api/v1/notifications/generate")).andExpect(status().isOk())).get("created").asInt();
        assertThat(first).isGreaterThanOrEqualTo(3);   // 1 ADMIN + 2 IT_STAFF için garanti uyarısı (diğer veriler de olabilir)
        as(admin, post("/api/v1/notifications/generate")).andExpect(jsonPath("$.created").value(0));   // idempotent
        as(it, get("/api/v1/notifications?type=WARRANTY_EXPIRING&severity=CRITICAL"))
                .andExpect(jsonPath("$.content[0].assetTag").value("NT-2"));
    }

    // ------------------------------------------------------------------ günlük sistem üretimi (FR-41, FR-45)

    /** Garantisi 20 gün sonra biten cihaz: 1 ADMIN ve 2 IT_STAFF için birer hatırlatma gerektirir. */
    private void assetWithExpiringWarranty(String tag) throws Exception {
        as(admin, post("/api/v1/assets"), "{\"assetTag\":\"" + tag + "\",\"categoryId\":" + categoryId + ",\"brand\":\"A\",\"model\":\"B\","
                + "\"warrantyStartDate\":\"2024-01-01\",\"warrantyEndDate\":\"" + java.time.LocalDate.now().plusDays(20) + "\"}")
                .andExpect(status().isCreated());
    }

    @Test
    void dailyGenerationRunsOncePerDayAndKeepsDeletedReminderAwayUntilTomorrow() throws Exception {
        assetWithExpiringWarranty("NG-1");
        assertThat(notifications.generateDaily()).isGreaterThanOrEqualTo(3);
        assertThat(auditCount("notifications", "CREATE")).isEqualTo(1);

        long id = read(as(it, get("/api/v1/notifications?type=WARRANTY_EXPIRING"))).get("content").get(0)
                .get("notificationId").asLong();
        as(it, delete("/api/v1/notifications/" + id)).andExpect(status().isNoContent());

        // Sunucu aynı gün yeniden uyanır veya 07.00 görevi çalışır: üretim de denetim satırı da yok
        assertThat(notifications.generateDaily()).isZero();
        as(it, get("/api/v1/notifications?type=WARRANTY_EXPIRING")).andExpect(jsonPath("$.totalElements").value(0));
        assertThat(auditCount("notifications", "CREATE")).isEqualTo(1);
    }

    @Test
    void yesterdaysOrManualGenerationDoesNotBlockTodaysRun() throws Exception {
        jdbc.update("INSERT INTO audit_logs (action, entity_type, new_values, created_at) "
                + "VALUES ('CREATE', 'notifications', '{\"trigger\":\"SCHEDULED\",\"created\":0}', CURRENT_DATE - interval '1 second')");
        as(admin, post("/api/v1/notifications/generate")).andExpect(status().isOk());
        assetWithExpiringWarranty("NG-2");
        assertThat(notifications.generateDaily()).isEqualTo(3);
    }

    @Test
    void schedulingIsOffInTests() {
        assertThat(context.getBeansOfType(SchedulingConfig.class)).isEmpty();
    }

    @Test
    void auditLogsAdminOnlyWithFiltersAndLoginRoleStatusAudits() throws Exception {
        // başarısız giriş (yanlış parola) -> LOGIN_FAILED
        mvc.perform(post("/api/v1/auth/login").contentType(APPLICATION_JSON)
                .content(json.writeValueAsString(Map.of("email", "notifi.b@itops.local", "password", "yanlis-parola-1"))))
                .andExpect(status().isUnauthorized());
        int userBId = jdbc.queryForObject("SELECT user_id FROM users WHERE employee_id = ?", Integer.class, empB);
        as(admin, patch("/api/v1/users/" + userBId + "/role"), "{\"role\":\"IT_STAFF\"}").andExpect(status().isOk());
        as(admin, patch("/api/v1/users/" + userBId + "/status"), "{\"status\":\"DISABLED\"}").andExpect(status().isOk());

        as(admin, get("/api/v1/audit-logs?action=ROLE_CHANGE&entityType=users&entityId=" + userBId))
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].oldValues.role").value("EMPLOYEE"))
                .andExpect(jsonPath("$.content[0].newValues.role").value("IT_STAFF"))
                .andExpect(jsonPath("$.content[0].actorName").value("Ali Yonetici"));
        as(admin, get("/api/v1/audit-logs?action=STATUS_CHANGE&entityId=" + userBId)).andExpect(jsonPath("$.totalElements").value(1));
        as(admin, get("/api/v1/audit-logs?action=LOGIN_FAILED&entityId=" + userBId))
                .andExpect(jsonPath("$.content[0].newValues.reason").value("BAD_PASSWORD"));
        as(admin, get("/api/v1/audit-logs?action=LOGIN_SUCCESS")).andExpect(status().isOk());
        as(it, get("/api/v1/audit-logs")).andExpect(status().isForbidden());
        as(userA, get("/api/v1/audit-logs")).andExpect(status().isForbidden());
    }
}
