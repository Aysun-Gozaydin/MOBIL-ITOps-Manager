package com.itops.manager.integration;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.itops.manager.TestSecrets;
import jakarta.persistence.EntityManager;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.dao.DataAccessException;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.transaction.TestTransaction;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.transaction.annotation.Transactional;

import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Gerçek PostgreSQL (YALNIZCA itops_mobile_test) + gerçek trigger/CHECK'ler + tüm güvenlik zinciri.
 * Her test @Transactional: test bitince TUM değişiklikler geri alınır; veritabanında iz kalmaz.
 *
 * Not: Test transaction'i süresince bütün MockMvc istekleri aynı Hibernate oturumunu kullanır.
 * JDBC ile doğrudan veri değiştirildikten sonra refresh() çağrılır ki filtre güncel satırı okusun.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@Transactional
class AuthIntegrationTest {

    private static final String ADMIN_EMAIL = "admin.test@itops.local";
    private static final String EMP_EMAIL = "calisan.test@itops.local";
    private static final String APPLICANT_EMAIL = "basvuran.test@itops.local";
    private static final String NEWHIRE_EMAIL = "yeni.test@itops.local";
    private static final String ADMIN_PW = "Admin-Parola-1";
    private static final String EMP_PW = "Calisan-Parola-1";

    @DynamicPropertySource
    static void props(DynamicPropertyRegistry registry) {
        TestSecrets.register(registry);
    }

    @Autowired MockMvc mvc;
    @Autowired JdbcTemplate jdbc;
    @Autowired PasswordEncoder encoder;
    @Autowired EntityManager em;
    @Autowired jakarta.persistence.EntityManagerFactory emf;
    @Autowired ObjectMapper json;

    private int adminId;
    private int empUserId;
    private int empEmployeeId;
    private int newHireEmployeeId;

    @BeforeEach
    void setUp() {
        // Güvenlik kilidi: yanlış veritabanına bağlandıysak hiçbir şey yazmadan dur.
        assertThat(jdbc.queryForObject("SELECT current_database()", String.class)).isEqualTo("itops_mobile_test");

        int dept = jdbc.queryForObject(
                "INSERT INTO departments (name) VALUES ('Test Departmani') RETURNING department_id", Integer.class);
        int adminEmp = employee(dept, ADMIN_EMAIL);
        empEmployeeId = employee(dept, EMP_EMAIL);
        employee(dept, APPLICANT_EMAIL);
        newHireEmployeeId = employee(dept, NEWHIRE_EMAIL);

        // Ilk ADMIN: INSERT'te onaylayan gerekmez (fn_users_guard yalnızca PENDING -> ACTIVE UPDATE'ini denetler).
        adminId = user(adminEmp, ADMIN_PW, "ADMIN", null);
        empUserId = user(empEmployeeId, EMP_PW, "EMPLOYEE", adminId);
    }

    private int employee(int dept, String email) {
        return jdbc.queryForObject("INSERT INTO employees (department_id, first_name, last_name, email, hire_date) "
                + "VALUES (?, 'Test', 'Kisi', ?, CURRENT_DATE) RETURNING employee_id", Integer.class, dept, email);
    }

    private int user(int employeeId, String password, String role, Integer approvedBy) {
        return jdbc.queryForObject("INSERT INTO users (employee_id, password_hash, role, account_status, approved_by_id, approved_at) "
                        + "VALUES (?, ?, ?, 'ACTIVE', ?, CASE WHEN ?::int IS NULL THEN NULL ELSE now() END) RETURNING user_id",
                Integer.class, employeeId, encoder.encode(password), role, approvedBy, approvedBy);
    }

    private void refresh() {
        em.flush();
        em.clear();
    }

    private Map<String, Object> userRow(String email) {
        refresh();
        return jdbc.queryForMap("SELECT u.* FROM users u JOIN employees e USING (employee_id) WHERE e.email = ?", email);
    }

    private ResultActions login(String email, String password) throws Exception {
        return mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content(json.writeValueAsString(Map.of("email", email, "password", password))));
    }

    private String token(String email, String password) throws Exception {
        String body = login(email, password).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return json.readTree(body).get("accessToken").asText();
    }

    private ResultActions as(String token, org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder req)
            throws Exception {
        return mvc.perform(req.header("Authorization", "Bearer " + token));
    }

    // ------------------------------------------------------------------ uçtan uca

    @Test
    void registerThenAdminApprovesThenEmployeeLogsIn() throws Exception {
        mvc.perform(post("/api/v1/auth/register").contentType(MediaType.APPLICATION_JSON)
                        .content(json.writeValueAsString(Map.of("email", "BASVURAN.Test@itops.local", "password", "Basvuru-Parola-1"))))
                .andExpect(status().isAccepted());
        Map<String, Object> row = userRow(APPLICANT_EMAIL);
        assertThat(row.get("account_status")).isEqualTo("PENDING");
        assertThat(row.get("role")).isEqualTo("EMPLOYEE");
        int applicantId = (Integer) row.get("user_id");

        login(APPLICANT_EMAIL, "Basvuru-Parola-1").andExpect(status().isUnauthorized());   // onaysız giremez

        String adminToken = token(ADMIN_EMAIL, ADMIN_PW);
        as(adminToken, patch("/api/v1/users/" + applicantId + "/status").contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"ACTIVE\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accountStatus").value("ACTIVE"))
                .andExpect(jsonPath("$.approvedById").value(adminId));

        String applicantToken = token(APPLICANT_EMAIL, "Basvuru-Parola-1");
        as(applicantToken, get("/api/v1/auth/me")).andExpect(status().isOk())
                .andExpect(jsonPath("$.email").value(APPLICANT_EMAIL));
        assertThat(userRow(APPLICANT_EMAIL).get("last_login_at")).isNotNull();
    }

    @Test
    void registerForUnknownOrAlreadyRegisteredEmailGivesSameAnswerAndWritesNothing() throws Exception {
        int before = jdbc.queryForObject("SELECT count(*) FROM users", Integer.class);
        for (String email : new String[]{"olmayan@itops.local", EMP_EMAIL}) {
            mvc.perform(post("/api/v1/auth/register").contentType(MediaType.APPLICATION_JSON)
                            .content(json.writeValueAsString(Map.of("email", email, "password", "Basvuru-Parola-1"))))
                    .andExpect(status().isAccepted());
        }
        refresh();
        assertThat(jdbc.queryForObject("SELECT count(*) FROM users", Integer.class)).isEqualTo(before);
    }

    /** FR-03: uygun, kayıtsız, zaten hesabı olan ve pasif çalışan aynı cevabı alır; yalnızca uygun olana hesap açılır. */
    @Test
    void registerAnswerIsTheFr03SentenceInEveryCase() throws Exception {
        jdbc.update("UPDATE employees SET is_active = false WHERE employee_id = ?", newHireEmployeeId);
        int before = jdbc.queryForObject("SELECT count(*) FROM users", Integer.class);
        for (String email : new String[]{APPLICANT_EMAIL, "olmayan@itops.local", EMP_EMAIL, NEWHIRE_EMAIL}) {
            String body = mvc.perform(post("/api/v1/auth/register").contentType(MediaType.APPLICATION_JSON)
                            .content(json.writeValueAsString(Map.of("email", email, "password", "Basvuru-Parola-1"))))
                    .andExpect(status().isAccepted())
                    .andReturn().getResponse().getContentAsString(java.nio.charset.StandardCharsets.UTF_8);
            assertThat(json.readTree(body)).as(email).isEqualTo(json.valueToTree(Map.of("message",
                    "E-postanız kurumda kayıtlıysa yönetici onayından sonra giriş yapabilirsiniz.")));
        }
        refresh();
        assertThat(jdbc.queryForObject("SELECT count(*) FROM users", Integer.class)).isEqualTo(before + 1);
        assertThat(userRow(APPLICANT_EMAIL).get("account_status")).isEqualTo("PENDING");
    }

    @Test
    void adminCreatedUserMustChangePasswordBeforeUsingApi() throws Exception {
        String adminToken = token(ADMIN_EMAIL, ADMIN_PW);
        as(adminToken, post("/api/v1/users").contentType(MediaType.APPLICATION_JSON)
                .content("{\"employeeId\":" + newHireEmployeeId + ",\"role\":\"IT_STAFF\",\"temporaryPassword\":\"Gecici-Parola-1\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.mustChangePassword").value(true))
                .andExpect(jsonPath("$.approvedById").value(adminId));
        Map<String, Object> row = userRow(NEWHIRE_EMAIL);
        assertThat(row.get("account_status")).isEqualTo("ACTIVE");
        assertThat(row.get("must_change_password")).isEqualTo(true);
        assertThat((String) row.get("password_hash")).startsWith("$2a$10$");   // ck_users_password_bcrypt'ten geçti

        String tempToken = token(NEWHIRE_EMAIL, "Gecici-Parola-1");
        as(tempToken, get("/api/v1/users")).andExpect(status().isForbidden());
        as(tempToken, get("/api/v1/auth/me")).andExpect(status().isOk());
        String newToken = changePassword(tempToken, "Gecici-Parola-1", "Kalici-Parola-1");

        // Cevaptaki yeni token IT_STAFF yetkisiyle çalışır; geçici parolayla alınan token artık geçersizdir
        as(newToken, get("/api/v1/users")).andExpect(status().isOk());
        as(tempToken, get("/api/v1/auth/me")).andExpect(status().isUnauthorized());
        login(NEWHIRE_EMAIL, "Gecici-Parola-1").andExpect(status().isUnauthorized());
        login(NEWHIRE_EMAIL, "Kalici-Parola-1").andExpect(status().isOk())
                .andExpect(jsonPath("$.mustChangePassword").value(false));
    }

    // ------------------------------------------------------------------ parola değişince eski token'lar

    /** Parolayı değiştirir ve cevaptaki yeni token'ı döner. */
    private String changePassword(String token, String current, String next) throws Exception {
        String body = as(token, post("/api/v1/auth/change-password").contentType(MediaType.APPLICATION_JSON)
                .content(json.writeValueAsString(Map.of("currentPassword", current, "newPassword", next))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.mustChangePassword").value(false))
                .andReturn().getResponse().getContentAsString();
        refresh();
        return json.readTree(body).get("accessToken").asText();
    }

    /** Denetim bulgusu 5: çalınan oturum, parola değişince kapanır. Başkasının oturumu etkilenmez. */
    @Test
    void changingPasswordRejectsEveryTokenIssuedBefore() throws Exception {
        String thisPhone = token(EMP_EMAIL, EMP_PW);
        String otherPhone = token(EMP_EMAIL, EMP_PW);
        String adminToken = token(ADMIN_EMAIL, ADMIN_PW);

        String renewed = changePassword(thisPhone, EMP_PW, "Yeni-Calisan-Parola-1");

        as(otherPhone, get("/api/v1/auth/me")).andExpect(status().isUnauthorized());
        as(thisPhone, get("/api/v1/auth/me")).andExpect(status().isUnauthorized());
        as(renewed, get("/api/v1/auth/me")).andExpect(status().isOk());
        as(token(EMP_EMAIL, "Yeni-Calisan-Parola-1"), get("/api/v1/auth/me")).andExpect(status().isOk());
        as(adminToken, get("/api/v1/auth/me")).andExpect(status().isOk());
    }

    @Test
    void failedPasswordChangeKeepsTokenValid() throws Exception {
        String empToken = token(EMP_EMAIL, EMP_PW);
        as(empToken, post("/api/v1/auth/change-password").contentType(MediaType.APPLICATION_JSON)
                .content("{\"currentPassword\":\"yanlis-parola\",\"newPassword\":\"Yeni-Calisan-Parola-1\"}"))
                .andExpect(status().isBadRequest());
        refresh();
        as(empToken, get("/api/v1/auth/me")).andExpect(status().isOk());
    }

    /** Demo parolaları SQL ile değiştirilir (final-release.md Parça 10): o oturumlar da kapanır. */
    @Test
    void passwordChangedDirectlyInDatabaseRejectsOldTokens() throws Exception {
        String empToken = token(EMP_EMAIL, EMP_PW);
        refresh();   // girişin bekleyen UPDATE'i, aşağıdaki SQL'in üstüne yazmasın
        jdbc.update("UPDATE users SET password_hash = ? WHERE user_id = ?", encoder.encode("Sql-Parola-1"), empUserId);
        refresh();
        as(empToken, get("/api/v1/auth/me")).andExpect(status().isUnauthorized());
    }

    // ------------------------------------------------------------------ kilit

    @Test
    void fiveWrongPasswordsLockAccountAndFailureStateIsNotRolledBack() throws Exception {
        for (int i = 0; i < 5; i++) {
            login(EMP_EMAIL, "yanlis-parola").andExpect(status().isUnauthorized());
        }
        // noRollbackFor çalışıyor mu? Başarısız giriş transaction'i rollback-only işaretlememeli.
        assertThat(TestTransaction.isActive()).isTrue();
        var holder = (org.springframework.orm.jpa.EntityManagerHolder)
                org.springframework.transaction.support.TransactionSynchronizationManager.getResource(emf);
        assertThat(holder.getEntityManager().getTransaction().getRollbackOnly()).isFalse();

        Map<String, Object> row = userRow(EMP_EMAIL);
        assertThat(row.get("failed_login_attempts")).isEqualTo(5);
        assertThat(row.get("locked_until")).isNotNull();

        // Doğru parola da kilit süresince reddedilir; mesaj aynı genel mesaj
        login(EMP_EMAIL, EMP_PW).andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.message").value(
                        com.itops.manager.exception.LoginFailedException.PUBLIC_MESSAGE));

        // Kilit süresi geçmiş gibi yap: otomatik açılır, sayaç sıfırlanır
        jdbc.update("UPDATE users SET locked_until = now() - interval '1 second' WHERE user_id = ?", empUserId);
        refresh();
        login(EMP_EMAIL, EMP_PW).andExpect(status().isOk());
        row = userRow(EMP_EMAIL);
        assertThat(row.get("failed_login_attempts")).isEqualTo(0);
        assertThat(row.get("locked_until")).isNull();
    }

    /** E3: uygulamanın varsayılan ayarıyla verilen token 8 saat geçerli (JWT_EXPIRATION tanımlıysa bu test onu görür). */
    @Test
    void loginTokenIsValidForEightHours() throws Exception {
        var response = json.readTree(login(EMP_EMAIL, EMP_PW).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        assertThat(response.get("expiresInSeconds").asLong()).isEqualTo(8 * 60 * 60);

        String payload = response.get("accessToken").asText().split("\\.")[1];
        var claims = json.readTree(java.util.Base64.getUrlDecoder().decode(payload));
        assertThat(claims.get("exp").asLong() - claims.get("iat").asLong()).isEqualTo(8 * 60 * 60);
    }

    @Test
    void uppercaseEmailLogsIn() throws Exception {
        login("CALISAN.TEST@ITOPS.LOCAL", EMP_PW).andExpect(status().isOk());
    }

    // ------------------------------------------------------------------ durum / son admin

    @Test
    void rejectedApplicationActivatedLaterRecordsApprover() throws Exception {
        int applicant = jdbc.queryForObject("INSERT INTO users (employee_id, password_hash) "
                        + "SELECT employee_id, ? FROM employees WHERE email = ? RETURNING user_id",
                Integer.class, encoder.encode("Basvuru-Parola-1"), APPLICANT_EMAIL);
        String adminToken = token(ADMIN_EMAIL, ADMIN_PW);

        as(adminToken, patch("/api/v1/users/" + applicant + "/status").contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"DISABLED\"}")).andExpect(status().isOk())
                .andExpect(jsonPath("$.accountStatus").value("DISABLED"));
        assertThat(userRow(APPLICANT_EMAIL).get("approved_by_id")).isNull();

        // DISABLED -> ACTIVE: trigger onaylayan istemez; Service işlemi yapan Admin'i yazar.
        as(adminToken, patch("/api/v1/users/" + applicant + "/status").contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"ACTIVE\"}")).andExpect(status().isOk());
        Map<String, Object> row = userRow(APPLICANT_EMAIL);
        assertThat(row.get("account_status")).isEqualTo("ACTIVE");
        assertThat(row.get("approved_by_id")).isEqualTo(adminId);
        assertThat(row.get("approved_at")).isNotNull();
    }

    @Test
    void lastActiveAdminCannotDisableOrDemoteHimself() throws Exception {
        String adminToken = token(ADMIN_EMAIL, ADMIN_PW);
        as(adminToken, patch("/api/v1/users/" + adminId + "/status").contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"DISABLED\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.message").value(org.hamcrest.Matchers.containsString("son aktif ADMIN")));
        as(adminToken, patch("/api/v1/users/" + adminId + "/role").contentType(MediaType.APPLICATION_JSON)
                .content("{\"role\":\"EMPLOYEE\"}")).andExpect(status().isConflict());
        Map<String, Object> row = userRow(ADMIN_EMAIL);
        assertThat(row.get("account_status")).isEqualTo("ACTIVE");
        assertThat(row.get("role")).isEqualTo("ADMIN");
    }

    @Test
    void deactivatingEmployeeImmediatelyInvalidatesExistingToken() throws Exception {
        String empToken = token(EMP_EMAIL, EMP_PW);
        as(empToken, get("/api/v1/auth/me")).andExpect(status().isOk());

        // fn_employees_deactivate bağlı hesabı DISABLED yapar
        jdbc.update("UPDATE employees SET is_active = false WHERE employee_id = ?", empEmployeeId);
        refresh();
        assertThat(userRow(EMP_EMAIL).get("account_status")).isEqualTo("DISABLED");
        as(empToken, get("/api/v1/auth/me")).andExpect(status().isUnauthorized());
        login(EMP_EMAIL, EMP_PW).andExpect(status().isUnauthorized());
    }

    @Test
    void adminUpdatesLinkedEmployeeProfileAndEmployeeUpdatesOwnPhone() throws Exception {
        String adminToken = token(ADMIN_EMAIL, ADMIN_PW);
        as(adminToken, put("/api/v1/users/" + empUserId).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"firstName\":\"Ayşe\",\"lastName\":\"Işık\",\"phone\":\"0532 000 00 01\",\"jobTitle\":\"Analist\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.lastName").value("Işık"))
                .andExpect(jsonPath("$.email").value(EMP_EMAIL));
        refresh();
        Map<String, Object> emp = jdbc.queryForMap("SELECT * FROM employees WHERE employee_id = ?", empEmployeeId);
        assertThat(emp.get("first_name")).isEqualTo("Ayşe");
        assertThat(emp.get("job_title")).isEqualTo("Analist");
        assertThat(emp.get("email")).isEqualTo(EMP_EMAIL);   // e-posta değişmez

        String empToken = token(EMP_EMAIL, EMP_PW);
        as(empToken, put("/api/v1/auth/me").contentType(MediaType.APPLICATION_JSON)
                .content("{\"phone\":\"0555 999 88 77\"}")).andExpect(status().isOk());
        refresh();
        assertThat(jdbc.queryForObject("SELECT phone FROM employees WHERE employee_id = ?", String.class, empEmployeeId))
                .isEqualTo("0555 999 88 77");
        as(empToken, put("/api/v1/users/" + empUserId).contentType(MediaType.APPLICATION_JSON)
                .content("{\"firstName\":\"X\",\"lastName\":\"Y\"}")).andExpect(status().isForbidden());
    }

    @Test
    void employeeCannotSeeUserList() throws Exception {
        as(token(EMP_EMAIL, EMP_PW), get("/api/v1/users")).andExpect(status().isForbidden());
    }

    // ------------------------------------------------------------------ veritabanı son savunma hattı

    @Test
    void databaseRejectsPendingToActiveWithoutApprover() {
        int applicant = jdbc.queryForObject("INSERT INTO users (employee_id, password_hash) "
                        + "SELECT employee_id, ? FROM employees WHERE email = ? RETURNING user_id",
                Integer.class, encoder.encode("Basvuru-Parola-1"), APPLICANT_EMAIL);
        assertThatThrownBy(() -> jdbc.update("UPDATE users SET account_status = 'ACTIVE' WHERE user_id = ?", applicant))
                .isInstanceOf(DataAccessException.class)
                .hasMessageContaining("aktif ADMIN");
    }

    @Test
    void databaseRejectsUserDelete() {
        assertThatThrownBy(() -> jdbc.update("DELETE FROM users WHERE user_id = ?", empUserId))
                .isInstanceOf(DataAccessException.class)
                .hasMessageContaining("silinemez");
    }

    @Test
    void databaseRejectsPlainTextPassword() {
        assertThatThrownBy(() -> jdbc.update("UPDATE users SET password_hash = 'duz-metin' WHERE user_id = ?", empUserId))
                .isInstanceOf(DataAccessException.class)
                .hasMessageContaining("ck_users_password_bcrypt");
    }

}
