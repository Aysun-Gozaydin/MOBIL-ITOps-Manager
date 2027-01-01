# Kimlik ve yetkinin ortak bağlamı

> Güvenlik prompt'larına ve giriş, kayıt, parola ekranlarının prompt'larına `tool/sync_prompts.py` ile yerleşir.

<!-- icerik -->
### Kimlik uçları ve kim çağırabilir?

| Uç (`/api/v1`) | Token | Kim? | Başarılı cevap | Hatalar |
|---|---|---|---|---|
| `POST /auth/login` | Hayır | Herkes | 200 `LoginResponse` | 400, 401 |
| `POST /auth/register` | Hayır | Herkes | 202 `{"message": "…"}` | 400 |
| `GET /auth/me` | Evet | Üç rol, parola zorunluyken de | 200 `UserResponse` | 401 |
| `PUT /auth/me` | Evet | Üç rol, yalnızca kendi telefonu | 200 `UserResponse` | 400, 401 |
| `POST /auth/change-password` | Evet | Üç rol, parola zorunluyken de | 200 `LoginResponse`, yeni token | 400, 401 |
| `POST /auth/logout` | Evet | Üç rol, parola zorunluyken de | 204 | 401 |

Ayrıca `GET /api/health` ve `GET /api/health/live` tokensızdır; kullanıcı verisi döndürmez. Kimlik ekranlarında rol farkı yoktur. Hesabı yalnızca `ADMIN` onaylar, kapatır ve rolünü değiştirir.

### Kimliğin tabloları

| Tablo | Alanlar ve kurallar |
|---|---|
| `users` | `user_id`, `employee_id` (tekil: çalışan başına bir hesap), `password_hash`, `role` (`ADMIN`, `IT_STAFF`, `EMPLOYEE`), `account_status` (`PENDING`, `ACTIVE`, `DISABLED`), `must_change_password`, `failed_login_attempts`, `locked_until`, `last_login_at`, `approved_by_id`, `approved_at` |
| `employees` | Giriş adı olan `email` (tekil, küçük harf), `first_name`, `last_name`, `phone`, `job_title`, `department_id`, `is_active` |
| `audit_logs` | Başarılı ve başarısız girişler (`LOGIN_SUCCESS`, `LOGIN_FAILED`) |

- `ck_users_password_bcrypt`: BCrypt biçiminde olmayan değer yazılamaz. `trg_users_no_delete`: hesap silinemez.
- `fn_users_guard`: onay için başka bir aktif `ADMIN` gerekir; pasif çalışanın hesabı açılamaz. `fn_employees_deactivate`: çalışan pasife alınınca hesabı kapanır.

### Kimliğin API örnekleri

`POST /auth/login` ve `/auth/register` gövdesi `{"email": "ad.soyad@itops.local", "password": "…"}`; `POST /auth/change-password` gövdesi `{"currentPassword": "…", "newPassword": "…"}`. `LoginResponse`:

```json
{"accessToken": "…", "tokenType": "Bearer", "expiresInSeconds": 28800, "role": "EMPLOYEE", "mustChangePassword": false}
```

`GET /auth/me`:

```json
{"userId": 12, "employeeId": 34, "email": "ad.soyad@itops.local", "firstName": "Ad", "lastName": "Soyad", "phone": null, "jobTitle": "Uzman", "role": "EMPLOYEE",
 "accountStatus": "ACTIVE", "mustChangePassword": false, "lastLoginAt": "2026-12-25T06:30:00Z", "approvedById": 1, "approvedAt": "2026-12-01T09:00:00Z", "createdAt": "2026-12-01T08:00:00Z"}
```

| Durum | Mesaj |
|---|---|
| 401, girişte; yanlış parola, bilinmeyen e-posta, kilitli, onaysız veya kapalı hesap | "E-posta veya parola hatalı ya da hesap kullanıma açık değil" |
| 202, kayıtta; e-posta kurumda olsa da olmasa da | "E-postanız kurumda kayıtlıysa yönetici onayından sonra giriş yapabilirsiniz." |
| 400, parola değişiminde | "Mevcut parola hatalı" |
| 403, parola değişimi zorunluyken başka uç | "Devam etmeden önce parolanızı değiştirmelisiniz" |

### Kimlik dosyaları

| Katman | Dosyalar |
|---|---|
| Mobil | `models/user.dart`, `services/token_storage.dart`, `services/api_client.dart`, `repositories/auth_repository.dart`, `providers/auth_provider.dart`, `startup_provider.dart`, `register_provider.dart`, `form_submit_provider.dart`, `core/validators.dart`, `core/permissions.dart`, `core/app_router.dart` |
| Ekran | `screens/auth/login_screen.dart`, `register_screen.dart`, `change_password_screen.dart` |
| Backend | `AuthController`, `AuthService`, `PasswordPolicy`, `JwtService`, `JwtAuthenticationFilter`, `AppUserDetailsService`, `SecurityConfig` |
<!-- /icerik -->
