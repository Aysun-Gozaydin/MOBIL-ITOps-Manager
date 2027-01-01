import java.nio.charset.StandardCharsets;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;

/**
 * Standart girdiden okunan parola için istenen sayıda, her biri ayrı tuzlu BCrypt özeti yazar.
 * Backend'in kullandığı sınıf ve maliyettir (SecurityConfig.passwordEncoder). Yalnızca change_demo_passwords.py çağırır.
 */
class BcryptBatch {
    public static void main(String[] args) throws Exception {
        String password = new String(System.in.readAllBytes(), StandardCharsets.UTF_8);
        BCryptPasswordEncoder encoder = new BCryptPasswordEncoder();
        for (int i = Integer.parseInt(args[0]); i > 0; i--) {
            String hash = encoder.encode(password);
            if (!encoder.matches(password, hash)) {
                throw new IllegalStateException("Özet parolayla eşleşmedi");
            }
            System.out.println(hash);
        }
    }
}
