# Talep modülünün ortak bağlamı

> Bu modülün ve ekranlarının prompt'larına `tool/sync_prompts.py` ile yerleşir.

<!-- icerik -->
### Talebin tabloları

| Tablo | Alanlar ve kurallar |
|---|---|
| `support_tickets` | `ticket_id`, `requester_id` (açan çalışan), `asset_id`?, `assigned_to_id`?, `ticket_type`, `category`, `title` (200), `description`?, `priority` (varsayılan `MEDIUM`), `status` (varsayılan `OPEN`), `resolution_note`? (1000), `created_at`, `resolved_at`?, `updated_at`, `updated_by_id` |
| `ticket_comments` | `comment_id`, `ticket_id`, `author_id` (çalışan), `body` (2000), `created_at` |
| `ticket_status_history` | `history_id`, `ticket_id`, `old_status`?, `new_status`, `changed_by_id`, `changed_at` |

- **Kısıtlar:** çözülen ve kapanan talepte `resolved_at` ve `resolution_note` dolu olmak zorundadır (`ck_tickets_resolved_consistency`, `ck_tickets_resolution_note`); işlemdeki ve bekleyen talepte atanan zorunludur
  (`ck_tickets_assignee_required`).
- **Tetikleyiciler:** `trg_tickets_02_guard` durum geçişini ve atananın BT personeli olmasını denetler; `trg_tickets_03_history` geçmiş satırını yazar; `trg_tickets_04_notify` atanana ve açana bildirim üretir; `trg_tickets_no_delete` silmeyi engeller.
  Geçmiş satırı değiştirilemez (`trg_ticket_history_immutable`).
- **Silme politikası:** talep silinmez, kapatılır. Yalnızca yorum silinir; metni `audit_logs`'ta kalır.

### Talebin API örnekleri

`GET /tickets?page=0&size=20&open=true` cevabındaki `content` satırı:

```json
{"ticketId": 12, "title": "Laptop ekranı titriyor", "ticketType": "INCIDENT", "category": "HARDWARE", "priority": "MEDIUM", "status": "OPEN", "requesterId": 7,
 "requesterName": "Ad Soyad", "requesterDepartment": "Muhasebe", "assignedToId": null, "assigneeName": null, "assetId": 1, "assetTag": "A-0001",
 "createdAt": "2026-12-25T07:00:00Z", "updatedAt": "2026-12-25T08:00:00Z", "resolvedAt": null, "ageHours": 30}
```

`GET /tickets/{id}` ve yorum silme dışındaki bütün işlemler:

```json
{"ticket": {"ticketId": 12, "status": "OPEN"}, "description": "Ekran zaman zaman titriyor.", "resolutionNote": null, "resolutionMinutes": null,
 "comments": [{"commentId": 1, "authorId": 7, "authorName": "Ad Soyad", "authorRole": "EMPLOYEE", "body": "Sabahları daha sık oluyor.", "createdAt": "2026-12-25T07:30:00Z"}],
 "history": [{"historyId": 1, "oldStatus": null, "newStatus": "OPEN", "changedById": 7, "changedByName": "Ad Soyad", "changedAt": "2026-12-25T07:00:00Z"}]}
```

(`ticket` nesnesi liste satırının bütün alanlarını taşır.) Yeni talep gövdesi; `EMPLOYEE`'de `priority` anahtarı hiç bulunmaz:

```json
{"title": "Laptop ekranı titriyor", "description": "Sabahtan beri", "ticketType": "INCIDENT", "category": "HARDWARE", "priority": "HIGH", "assetId": 1}
```

`GET /tickets/workload` satırı:

```json
{"employeeId": 31, "staffName": "Ad Soyad", "activeTickets": 1, "highPriorityTickets": 0, "openMaintenance": 2}
```

### Talep modülünün dosyaları

| Katman | Dosyalar |
|---|---|
| Model | `lib/models/ticket.dart`, `lib/models/ticket_filters.dart`, `lib/models/enums.dart` |
| Repository | `lib/repositories/ticket_repository.dart` |
| Provider | `lib/providers/ticket_list_provider.dart`, `lib/providers/ticket_list_request.dart`, `lib/providers/ticket_detail_provider.dart` |
| Ekran | `lib/screens/tickets/ticket_list_screen.dart`, `lib/screens/tickets/ticket_detail_screen.dart`, `lib/screens/tickets/ticket_form_screen.dart` ve `widgets/` |
| Backend | `TicketController`, `TicketService`, `TicketDtos`, `TicketQueryRepository` |
<!-- /icerik -->
