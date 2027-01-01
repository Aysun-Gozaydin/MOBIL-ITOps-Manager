# Profil ve ayarlar modülünün ortak bağlamı

> Bu modülün ve ekranlarının prompt'larına `tool/sync_prompts.py` ile yerleşir.

<!-- icerik -->
### Profilin verisi

- Kişi bilgisi `users` ve `employees` tablolarındadır: `first_name`, `last_name`, `email`, `phone`? (30), `job_title`?, `role`, `last_login_at`?, `created_at`. Kullanıcı yalnızca `employees.phone` alanını değiştirir.
- Birim adı `departments.name` alanındadır ve ayrı istekle gelir.
- Tema ve tanıtımın görüldüğü bilgisi veritabanında değil telefondadır (`shared_preferences`: `theme_mode`, `intro_seen`).

### Profilin API örnekleri

`GET /auth/me` ve `PUT /auth/me` cevabı:

```json
{"userId": 5, "employeeId": 34, "firstName": "Ad", "lastName": "Soyad", "email": "ad.soyad@itops.local", "phone": "0532 000 00 00", "jobTitle": "Uzman",
 "role": "EMPLOYEE", "accountStatus": "ACTIVE", "mustChangePassword": false, "lastLoginAt": "2026-12-28T08:00:00Z", "createdAt": "2026-12-01T08:00:00Z"}
```

`PUT /auth/me` gövdesi tek alandır ve **her zaman** gönderilir; `null` telefonu siler:

```json
{"phone": "0532 000 00 00"}
```

Birim için `GET /employees/{employeeId}` cevabından yalnızca `departmentName` okunur. Hata örneği: 400 ve `fieldErrors` içinde "Telefon en fazla 30 karakter".

### Profil ve ayarlar modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model | `lib/models/user.dart`, `lib/models/employee.dart` |
| Repository ve servis | `lib/repositories/auth_repository.dart`, `lib/repositories/employee_repository.dart`, `lib/services/settings_storage.dart` |
| Provider | `lib/providers/profile_provider.dart`, `lib/providers/settings_provider.dart`, `lib/providers/auth_provider.dart` |
| Ekran | `lib/screens/profile/profile_screen.dart`, `lib/screens/profile/widgets/phone_sheet.dart`, `lib/screens/settings/settings_screen.dart` |
| Backend | `AuthController`, `AuthService`, `EmployeeController` |
<!-- /icerik -->
