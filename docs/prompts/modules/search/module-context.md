# Genel aramanın ortak bağlamı

> Bu modülün ve ekranlarının prompt'larına `tool/sync_prompts.py` ile yerleşir.

<!-- icerik -->
### Aramanın verisi

Yeni tablo ve yeni uç yoktur. Dört liste ucu aynı metinle çağrılır; sonuçlar `assets`, `support_tickets`, `assignments` ve `maintenance_records` tablolarından gelir, hiçbirine yazılmaz.

### Aramanın API örnekleri

`GET /assets?q=LT-0136&size=5&page=0` ve aynı parametrelerle `/tickets`, `/assignments`, `/maintenance`. Dördü de aynı sayfa biçimini döner; satırların alanları kendi modülünün modelidir (`AssetListItem`, `TicketItem`, `Assignment`, `MaintenanceItem`):

```json
{"content": [{"assetId": 285, "assetTag": "LT-0136"}], "page": 0, "size": 5, "totalElements": 1, "totalPages": 1}
```

`EMPLOYEE` `/assets`, `/assignments` ve `/maintenance` uçlarında 403 alır.

### Aramanın dosyaları

| Katman | Dosyalar |
|---|---|
| Provider | `lib/providers/search_provider.dart` |
| Ekran | `lib/screens/search/search_screen.dart`, `lib/screens/search/widgets/search_group_card.dart` |
| Kullanılan | Dört modülün repository'leri ve liste satırları |
| Backend | `AssetQueryRepository`, `TicketQueryRepository`, `AssignmentQueryRepository`, `MaintenanceQueryRepository` |
<!-- /icerik -->
