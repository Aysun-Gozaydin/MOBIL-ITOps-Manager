package com.itops.manager.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.Mac;
import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.Date;
import java.util.Optional;

/**
 * JWT üretir ve doğrular (jjwt, HMAC-SHA).
 *
 * Token kullanıcı kimliğini (sub = user_id), süreyi ve parolanın parmak izini (pwf) taşır. Rol, hesap
 * durumu ve "parola değiştirmeli" bilgisi tokena güvenilerek DEGIL, her istekte veritabanından okunur
 * (JwtAuthenticationFilter). Böylece pasifleştirme veya rol değişikliği hemen etkili olur.
 *
 * Parmak izi: veritabanındaki bcrypt özetinin, JWT anahtarıyla alınmış HMAC'i. Parola değişince özet de
 * değişir, eski token'ların parmak izi tutmaz ve reddedilirler. Özetin kendisi tokena yazılmaz.
 *
 * Secret loglanmaz ve hata mesajlarına yazılmaz.
 */
@Component
public class JwtService {

    static final int MIN_SECRET_BYTES = 32;

    private static final String PASSWORD_FINGERPRINT = "pwf";
    private static final String FINGERPRINT_ALGORITHM = "HmacSHA256";

    private final SecretKey key;
    private final Duration expiration;
    private final Clock clock;

    public JwtService(@Value("${app.security.jwt.secret}") String secret,
                      @Value("${app.security.jwt.expiration}") Duration expiration,
                      Clock clock) {
        byte[] secretBytes = secret.getBytes(StandardCharsets.UTF_8);
        if (secretBytes.length < MIN_SECRET_BYTES) {
            throw new IllegalStateException(
                    "JWT_SECRET en az " + MIN_SECRET_BYTES + " bayt olmalidir (su an " + secretBytes.length + ")");
        }
        if (expiration.isZero() || expiration.isNegative()) {
            throw new IllegalStateException("JWT_EXPIRATION pozitif bir sure olmalidir (ornek: 30m)");
        }
        this.key = Keys.hmacShaKeyFor(secretBytes);   // 32-47 bayt HS256, 48-63 HS384, 64+ HS512
        this.expiration = expiration;
        this.clock = clock;
    }

    /** Doğrulanmış tokenın içeriği. Parmak izi bulunmayan (eski biçimli) tokenda passwordFingerprint null'dır. */
    public record TokenClaims(Integer userId, String passwordFingerprint) {
    }

    public String generateToken(Integer userId, String passwordHash) {
        Instant now = clock.instant();
        return Jwts.builder()
                .subject(String.valueOf(userId))
                .claim(PASSWORD_FINGERPRINT, fingerprint(passwordHash))
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plus(expiration)))
                .signWith(key)
                .compact();
    }

    /** Imza ve süre geçerliyse tokenın içeriğini döndürür; aksi halde boş (hata fırlatmaz). */
    public Optional<TokenClaims> parse(String token) {
        try {
            Claims claims = Jwts.parser()
                    .verifyWith(key)
                    .clock(() -> Date.from(clock.instant()))
                    .build()
                    .parseSignedClaims(token)
                    .getPayload();
            return Optional.of(new TokenClaims(Integer.valueOf(claims.getSubject()),
                    claims.get(PASSWORD_FINGERPRINT, String.class)));
        } catch (JwtException | IllegalArgumentException e) {
            return Optional.empty();
        }
    }

    /** Token, kullanıcının ŞU ANKİ parolasıyla mı alınmış? Parmak izi olmayan token kabul edilmez. */
    public boolean matchesPassword(TokenClaims claims, String currentPasswordHash) {
        return claims.passwordFingerprint() != null && MessageDigest.isEqual(
                claims.passwordFingerprint().getBytes(StandardCharsets.UTF_8),
                fingerprint(currentPasswordHash).getBytes(StandardCharsets.UTF_8));
    }

    private String fingerprint(String passwordHash) {
        try {
            Mac mac = Mac.getInstance(FINGERPRINT_ALGORITHM);
            mac.init(key);
            return Base64.getUrlEncoder().withoutPadding()
                    .encodeToString(mac.doFinal(passwordHash.getBytes(StandardCharsets.UTF_8)));
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException(FINGERPRINT_ALGORITHM + " kullanilamiyor", e);
        }
    }

    public long getExpirationSeconds() {
        return expiration.toSeconds();
    }
}
