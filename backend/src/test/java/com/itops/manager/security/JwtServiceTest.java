package com.itops.manager.security;

import com.itops.manager.TestSecrets;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class JwtServiceTest {

    private static final Instant T0 = Instant.parse("2026-11-15T10:00:00Z");
    private static final String HASH = "$2a$04$" + "x".repeat(53);
    private static final String OTHER_HASH = "$2a$04$" + "y".repeat(53);
    private final String secret = TestSecrets.randomJwtSecret();

    private JwtService service(Instant now) {
        return new JwtService(secret, Duration.ofMinutes(30), Clock.fixed(now, ZoneOffset.UTC));
    }

    @Test
    void secretShorterThan32BytesIsRejectedAtStartup() {
        assertThatThrownBy(() -> new JwtService("31-bytes-secret-xxxxxxxxxxxxxxx", Duration.ofMinutes(30), Clock.systemUTC()))
                .isInstanceOf(IllegalStateException.class)
                .hasMessageContaining("en az 32 bayt")
                .hasMessageNotContaining("31-bytes-secret");   // secret mesaja yazılmaz
    }

    @Test
    void nonPositiveExpirationIsRejected() {
        assertThatThrownBy(() -> new JwtService(secret, Duration.ZERO, Clock.systemUTC()))
                .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void tokenRoundTripReturnsUserId() {
        JwtService jwt = service(T0);
        assertThat(jwt.parse(jwt.generateToken(42, HASH))).map(JwtService.TokenClaims::userId).contains(42);
        assertThat(jwt.getExpirationSeconds()).isEqualTo(1800);
    }

    @Test
    void expiredTokenIsRejected() {
        String token = service(T0).generateToken(42, HASH);
        assertThat(service(T0.plus(Duration.ofMinutes(29))).parse(token)).map(JwtService.TokenClaims::userId).contains(42);
        assertThat(service(T0.plus(Duration.ofMinutes(31))).parse(token)).isEmpty();
    }

    /** E3: 8 saatlik token 7:59'da geçerli, 8:01'de geçersiz. */
    @Test
    void eightHourTokenExpiresAfterEightHours() {
        Duration eightHours = Duration.ofHours(8);
        String token = new JwtService(secret, eightHours, Clock.fixed(T0, ZoneOffset.UTC)).generateToken(42, HASH);
        assertThat(service(T0.plus(eightHours).minusSeconds(60)).parse(token)).map(JwtService.TokenClaims::userId).contains(42);
        assertThat(service(T0.plus(eightHours).plusSeconds(60)).parse(token)).isEmpty();
    }

    @Test
    void tamperedOrForeignTokenIsRejected() {
        JwtService jwt = service(T0);
        String token = jwt.generateToken(42, HASH);
        String tampered = token.substring(0, token.length() - 2) + (token.endsWith("AA") ? "BB" : "AA");
        assertThat(jwt.parse(tampered)).isEmpty();

        JwtService other = new JwtService(TestSecrets.randomJwtSecret(), Duration.ofMinutes(30),
                Clock.fixed(T0, ZoneOffset.UTC));
        assertThat(jwt.parse(other.generateToken(42, HASH))).isEmpty();
        assertThat(jwt.parse("not-a-jwt")).isEmpty();
    }

    @Test
    void tokenMatchesOnlyThePasswordItWasIssuedFor() {
        JwtService jwt = service(T0);
        JwtService.TokenClaims claims = jwt.parse(jwt.generateToken(42, HASH)).orElseThrow();
        assertThat(jwt.matchesPassword(claims, HASH)).isTrue();
        assertThat(jwt.matchesPassword(claims, OTHER_HASH)).isFalse();
    }

    /** Bu kontrolden önce verilmiş token'larda parmak izi yoktur. */
    @Test
    void tokenWithoutFingerprintIsNotAccepted() {
        assertThat(service(T0).matchesPassword(new JwtService.TokenClaims(42, null), HASH)).isFalse();
    }

    @Test
    void passwordHashIsNotWrittenIntoToken() {
        String payload = new String(java.util.Base64.getUrlDecoder()
                .decode(service(T0).generateToken(42, HASH).split("\\.")[1]), java.nio.charset.StandardCharsets.UTF_8);
        assertThat(payload).contains("\"pwf\"").doesNotContain(HASH);
    }
}
