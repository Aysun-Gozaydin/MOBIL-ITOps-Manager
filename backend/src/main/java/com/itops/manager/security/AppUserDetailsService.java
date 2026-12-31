package com.itops.manager.security;

import com.itops.manager.entity.AccountStatus;
import com.itops.manager.entity.User;
import com.itops.manager.repository.UserRepository;
import com.itops.manager.service.EmailNormalizer;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.OffsetDateTime;
import java.util.Optional;

/**
 * Spring Security'nin UserDetailsService'i: kullanıcıyı veritabanından okuyup AuthenticatedUser'a çevirir.
 *
 * - enabled          = account_status ACTIVE ve bağlı çalışan aktif (pasif / onay bekleyen giremez)
 * - accountNonLocked = locked_until geçmişte veya boş
 *
 * Giriş adı employees.email'dir (şemada username kolonu yok). JWT filtresi loadUserByToken'ı kullanır:
 * kullanıcı tokendaki user_id ile bulunur, e-posta değişse bile token aynı kullanıcıyı gösterir.
 */
@Service
public class AppUserDetailsService implements UserDetailsService {

    private final UserRepository userRepository;
    private final JwtService jwtService;
    private final Clock clock;

    public AppUserDetailsService(UserRepository userRepository, JwtService jwtService, Clock clock) {
        this.userRepository = userRepository;
        this.jwtService = jwtService;
        this.clock = clock;
    }

    @Override
    @Transactional(readOnly = true)
    public AuthenticatedUser loadUserByUsername(String email) {
        return userRepository.findByEmailWithEmployee(EmailNormalizer.normalize(email))
                .map(this::toPrincipal)
                .orElseThrow(() -> new UsernameNotFoundException("Kullanıcı bulunamadı"));
    }

    /** Tokenın sahibi; token geçersizse veya parola token verildikten sonra değiştiyse boş. */
    @Transactional(readOnly = true)
    public Optional<AuthenticatedUser> loadUserByToken(String token) {
        return jwtService.parse(token)
                .flatMap(claims -> userRepository.findByIdWithEmployee(claims.userId())
                        .filter(user -> jwtService.matchesPassword(claims, user.getPasswordHash())))
                .map(this::toPrincipal);
    }

    private AuthenticatedUser toPrincipal(User user) {
        boolean enabled = user.getAccountStatus() == AccountStatus.ACTIVE && user.getEmployee().isActive();
        boolean nonLocked = !user.isLockedAt(OffsetDateTime.now(clock));
        return new AuthenticatedUser(user.getUserId(), user.getEmployee().getEmail(), user.getRole(),
                user.isMustChangePassword(), enabled, nonLocked, user.getEmployee().getEmployeeId());
    }
}
