# Bildirim modülünün ortak bağlamı

> Bu modülün ve ekranlarının prompt'larına `tool/sync_prompts.py` ile yerleşir.

<!-- icerik -->
### Bildirimin tablosu

| Tablo | Alanlar ve kurallar |
|---|---|
| `notifications` | `notification_id`, `recipient_id` (kullanıcı), `notification_type`, `severity`, `title` (200), `message`? (1000), `asset_id`?, `ticket_id`?, `maintenance_id`?, `dedup_key`? (150), `is_read`, `read_at`?, `created_at` |

- **Kim yazar?** Talep ve zimmet bildirimini veritabanı tetikleyicisi (`trg_tickets_04_notify`, `trg_assignments_02_after_insert`), bakım ve garanti hatırlatmasını backend'in günlük işi üretir: sunucu açılınca günde bir kez.
- **Çift kayıt:** aynı alıcıya aynı `dedup_key` ile ikinci satır yazılamaz (`uq_notifications_dedup`).
- **Silme politikası:** uygulamadaki gerçek satır silme iki yerdedir: bildirim ve talep yorumu. Silinen bildirim geri gelmez.

### Bildirimin API örnekleri

`GET /notifications?page=0&size=20&unread=true` cevabındaki `content` satırı:

```json
{"notificationId": 1, "notificationType": "TICKET_STATUS_CHANGED", "severity": "INFO", "title": "Talebiniz güncellendi: #12", "message": "Talep durumu: OPEN -> IN_PROGRESS",
 "assetId": null, "assetTag": null, "ticketId": 12, "maintenanceId": null, "read": false, "readAt": null, "createdAt": "2026-12-27T09:32:34.118736Z"}
```

`GET /notifications/unread-count`, `PATCH /notifications/{id}/read` ve `POST /notifications/read-all` aynı biçimde `{"unread": 3}` döner; `DELETE` 204 ve boş gövde döner.
Başkasının bildirimi, `ADMIN` için de 404'tür: varlığı gizlenir.

### Bildirim modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model ve kural | `lib/models/app_notification.dart`, `lib/core/notification_text.dart`, `lib/core/notification_target.dart` |
| Repository | `lib/repositories/notification_repository.dart` |
| Provider | `lib/providers/notification_list_provider.dart`, `lib/providers/notification_badge_provider.dart` |
| Ekran | `lib/screens/notifications/notification_list_screen.dart`, `lib/screens/notifications/widgets/notification_tile.dart` |
| Backend | `NotificationController`, `NotificationService`, `NotificationQueryRepository` |
<!-- /icerik -->
