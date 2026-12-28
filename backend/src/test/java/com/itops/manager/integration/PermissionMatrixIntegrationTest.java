package com.itops.manager.integration;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpMethod;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.web.servlet.mvc.method.annotation.RequestMappingHandlerMapping;
import org.springframework.web.util.ServletRequestPathUtils;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.request;

/**
 * docs/06-authentication-authorization.md "Ekran ve işlem bazında yetki tablosu" satırlarının
 * üç rolle (ADMIN, IT_STAFF, EMPLOYEE) denenmesi.
 *
 * Bu test ROL katmanını (SecurityConfig) doğrular. Tablodaki işaretler:
 * - N (✖) → rol katmanı reddeder: 403 "Bu işlem için yetkiniz yok".
 * - Y (✔) → rol katmanından geçer: 401/403/405 DEĞİL (var olmayan kayıt için 404, boş gövde için 400 normaldir).
 * - K (Kendi) → rol katmanından geçer; kaydın sahibi olmadığı için Service 403/404 dönebilir, ama 403 ise
 *   mesajı rol katmanınınki olamaz.
 * "Kendi" kurallarının asıl denemesi (kendi kaydı 200, başkasınınki 403/404) modül testlerindedir
 * (TicketIntegrationTest, AssignmentIntegrationTest, NotificationAuditIntegrationTest ...).
 *
 * Her satırın gerçekten bir Controller ucuna karşılık geldiği de kontrol edilir; böylece yanlış yazılmış
 * bir yol "izin verildi" sanılmaz.
 */
class PermissionMatrixIntegrationTest extends IntegrationTestBase {

    /** Var olmayan kayıt numarası: izinli rol Service'e kadar gider ve 404/400 alır. */
    private static final String X = "999999";

    /** SecurityConfig'in rol katmanında döndüğü 403 mesajı. */
    private static final String ROLE_DENIED = "Bu işlem için yetkiniz yok";

    @Autowired
    @Qualifier("requestMappingHandlerMapping")
    RequestMappingHandlerMapping handlerMapping;

    @ParameterizedTest(name = "[{index}] {0} {1} → ADMIN={2}, IT_STAFF={3}, EMPLOYEE={4} ({5})")
    @CsvSource(delimiter = '|', textBlock = """
            # Cihazlar
            GET    | /api/v1/assets                       | Y | Y | N | FR-13
            GET    | /api/v1/assets/my                    | Y | Y | Y | FR-14
            GET    | /api/v1/assets/{x}                   | Y | Y | K | FR-16
            POST   | /api/v1/assets                       | Y | Y | N | FR-17
            PUT    | /api/v1/assets/{x}                   | Y | Y | N | FR-18
            PATCH  | /api/v1/assets/{x}/status            | Y | Y | N | FR-19
            POST   | /api/v1/assets/{x}/locations         | Y | N | N | FR-20
            GET    | /api/v1/assets/{x}/timeline          | Y | Y | N | FR-21
            GET    | /api/v1/assets/{x}/assignments       | Y | Y | N | FR-23
            # Zimmet
            GET    | /api/v1/assignments                  | Y | Y | N | FR-22
            GET    | /api/v1/assignments/my               | Y | Y | Y | FR-23
            GET    | /api/v1/assignments/{x}              | Y | Y | K | FR-23
            POST   | /api/v1/assignments                  | Y | Y | N | FR-24
            POST   | /api/v1/assignments/{x}/acknowledge  | K | K | K | FR-25
            POST   | /api/v1/assignments/{x}/return       | Y | Y | N | FR-26
            POST   | /api/v1/assignments/{x}/transfer     | Y | Y | N | FR-27
            # Destek talepleri
            GET    | /api/v1/tickets                      | Y | Y | K | FR-28
            GET    | /api/v1/tickets/{x}                  | Y | Y | K | FR-31
            POST   | /api/v1/tickets                      | Y | Y | Y | FR-30
            POST   | /api/v1/tickets/{x}/comments         | Y | Y | K | FR-32
            DELETE | /api/v1/tickets/{x}/comments/{x}     | Y | K | K | FR-33
            PATCH  | /api/v1/tickets/{x}                  | Y | Y | N | FR-34
            PATCH  | /api/v1/tickets/{x}/assign           | Y | Y | N | FR-35
            PATCH  | /api/v1/tickets/{x}/status           | Y | Y | N | FR-36
            # Bakım
            GET    | /api/v1/maintenance                  | Y | Y | N | FR-37
            GET    | /api/v1/maintenance/{x}              | Y | Y | N | FR-37
            POST   | /api/v1/maintenance                  | Y | Y | N | FR-38
            PATCH  | /api/v1/maintenance/{x}/status       | Y | Y | N | FR-39
            PUT    | /api/v1/maintenance/{x}              | Y | Y | N | FR-40
            # Bildirimler
            GET    | /api/v1/notifications                | K | K | K | FR-41
            GET    | /api/v1/notifications/unread-count   | K | K | K | FR-42
            PATCH  | /api/v1/notifications/{x}/read       | K | K | K | FR-43
            POST   | /api/v1/notifications/read-all       | K | K | K | FR-43
            DELETE | /api/v1/notifications/{x}            | K | K | K | FR-44
            # Raporlar
            GET    | /api/v1/reports/me                   | Y | Y | Y | FR-10
            GET    | /api/v1/reports/overview             | Y | Y | N | FR-11
            GET    | /api/v1/reports/inventory            | Y | Y | N | FR-46
            GET    | /api/v1/reports/tickets              | Y | Y | N | FR-46
            GET    | /api/v1/reports/maintenance          | Y | Y | N | FR-46
            GET    | /api/v1/reports/costs                | Y | N | N | FR-47
            # Kullanıcı, rol ve profil
            GET    | /api/v1/users                        | Y | Y | N | FR-48
            GET    | /api/v1/users/{x}                    | Y | Y | N | FR-48
            POST   | /api/v1/users                        | Y | N | N | FR-52
            PATCH  | /api/v1/users/{x}/status             | Y | N | N | FR-49
            PATCH  | /api/v1/users/{x}/role               | Y | N | N | FR-50
            GET    | /api/v1/auth/me                      | Y | Y | Y | FR-53
            PUT    | /api/v1/auth/me                      | Y | Y | Y | FR-53
            GET    | /api/v1/employees                    | Y | Y | N | FR-24
            GET    | /api/v1/employees/{x}                | Y | Y | K | FR-53
            # Kategori, departman ve denetim kaydı
            GET    | /api/v1/asset-categories             | Y | Y | Y | FR-55
            POST   | /api/v1/asset-categories             | Y | Y | N | FR-56
            PUT    | /api/v1/asset-categories/{x}         | Y | Y | N | FR-56
            GET    | /api/v1/departments                  | Y | Y | Y | FR-57
            GET    | /api/v1/departments/{x}              | Y | Y | Y | FR-57
            POST   | /api/v1/departments                  | Y | N | N | FR-58
            PUT    | /api/v1/departments/{x}              | Y | N | N | FR-58
            PATCH  | /api/v1/departments/{x}/status       | Y | N | N | FR-59
            GET    | /api/v1/audit-logs                   | Y | N | N | FR-60
            GET    | /api/v1/audit-logs/entity-types      | Y | N | N | FR-60
            """)
    void roleLayerMatchesPermissionTable(String method, String pathTemplate,
                                         String adminAllowed, String itAllowed, String employeeAllowed,
                                         String requirement) throws Exception {
        String path = pathTemplate.replace("{x}", X);
        assertEndpointExists(method, path);

        check(admin, "ADMIN", method, path, adminAllowed);
        check(it, "IT_STAFF", method, path, itAllowed);
        check(userA, "EMPLOYEE", method, path, employeeAllowed);
    }

    private void check(String token, String role, String method, String path, String allowed) throws Exception {
        boolean hasBody = method.equals("POST") || method.equals("PUT") || method.equals("PATCH");
        var response = as(token, request(HttpMethod.valueOf(method), path), hasBody ? "{}" : null)
                .andReturn().getResponse();
        int status = response.getStatus();
        String message = status == 403
                ? json.readTree(response.getContentAsString()).path("message").asText() : "";

        switch (allowed) {
            case "Y" -> assertThat(status).as("%s %s %s için izin bekleniyordu", role, method, path)
                    .isNotIn(401, 403, 405);
            case "K" -> {
                assertThat(status).as("%s %s %s rol katmanından geçmeliydi", role, method, path)
                        .isNotIn(401, 405);
                assertThat(message).as("%s %s %s rol katmanında reddedildi", role, method, path)
                        .isNotEqualTo(ROLE_DENIED);
            }
            case "N" -> {
                assertThat(status).as("%s %s %s için 403 bekleniyordu", role, method, path).isEqualTo(403);
                assertThat(message).isEqualTo(ROLE_DENIED);
            }
            default -> throw new IllegalArgumentException("Bilinmeyen işaret: " + allowed);
        }
    }

    private void assertEndpointExists(String method, String path) throws Exception {
        MockHttpServletRequest req = new MockHttpServletRequest(method, path);
        ServletRequestPathUtils.parseAndCache(req);
        assertThat(handlerMapping.getHandler(req)).as("%s %s için Controller ucu yok", method, path).isNotNull();
    }
}
