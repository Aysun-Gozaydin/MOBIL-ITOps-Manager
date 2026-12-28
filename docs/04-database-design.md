# Veritabanı Tasarımı

> Tablolar, alanlar, ilişkiler ve veri bütünlüğü kuralları (PostgreSQL).

**Durum:** Onaylandı · **Tarih:** 2026-12-16 · **Karşıladığı isterler:** R02, R03, R04 (bkz. `07-requirements-checklist.md`)

Bu doküman, şema boş bir PostgreSQL 16 veritabanına kurulup tabloların gerçek yapısından çıkarılarak hazırlandı.
Şemada **22 tablo** ve **45 yabancı anahtar (FK)** var; hoca en az 15 tablo istiyor.

## Tablo listesi

| # | Tablo | Ne tutar? | Mobilde kullanılıyor mu? |
|---|---|---|---|
| 1 | `departments` | Departmanlar | Evet |
| 2 | `employees` | Tüm çalışanlar. Ayrılan çalışan silinmez, pasif yapılır | Evet |
| 3 | `users` | Giriş hesabı ve rol. Giriş adı çalışanın e-postasıdır | Evet |
| 4 | `asset_categories` | Cihaz türleri (dizüstü, yazıcı...) ve bakım aralığı | Evet |
| 5 | `assets` | Cihazların ana kartı | Evet |
| 6 | `computer_specs` | Bilgisayar teknik özellikleri | Evet |
| 7 | `printer_specs` | Yazıcı teknik özellikleri | Evet |
| 8 | `network_device_specs` | Ağ cihazı teknik özellikleri | Evet |
| 9 | `monitor_specs` | Monitör teknik özellikleri | Evet |
| 10 | `asset_location_history` | Cihazın güncel ve eski konumları | Evet |
| 11 | `assignments` | Zimmet, iade ve devir geçmişi | Evet |
| 12 | `support_tickets` | Destek talepleri | Evet |
| 13 | `ticket_comments` | Talep yorumları | Evet |
| 14 | `ticket_status_history` | Talebin durum geçmişi | Evet |
| 15 | `maintenance_records` | Bakım kayıtları | Evet |
| 16 | `maintenance_status_history` | Bakımın durum geçmişi | Evet |
| 17 | `fault_records` | Arıza kayıtları | Dolaylı |
| 18 | `notifications` | Uygulama içi bildirimler | Evet |
| 19 | `suppliers` | Tedarikçiler | Dolaylı |
| 20 | `purchases` | Satın alma ve fatura bilgisi | Dolaylı |
| 21 | `warranty_service_records` | Garanti servisine gönderim kayıtları | Dolaylı |
| 22 | `audit_logs` | Kim, ne zaman, neyi değiştirdi kaydı | Evet (salt okunur) |

**Evet:** ekranda gösterilir veya değiştirilir. **Dolaylı:** kendi ekranı yok; bilgisi başka bir ekranda görünür: arıza ve garanti servisi cihazın yaşam döngüsünde,
tedarikçi ve fatura cihaz detayında. Departman ve denetim kaydı ekranları kapsam ekiyle Adım 13'te geldi. Kullanılmayan tablo yoktur (2026-12-28'de denetlendi).

## İlişkiler (ER)

Okuma: `||--o{` "bir kayda sıfır veya çok kayıt bağlanır", `||--o|` "bir kayda en fazla bir kayıt bağlanır" demektir.
Okunabilir olması için üç şemaya bölündü ve yalnızca ana ilişkiler gösterildi; tam FK listesi tabloların alanlarında yazıyor.

### Kişiler ve envanter

```mermaid
erDiagram
    departments ||--o{ employees : "çalışır"
    employees ||--o| users : "hesabı"
    departments |o--o{ assets : "ortak cihaz"
    asset_categories ||--o{ assets : "türü"
    suppliers ||--o{ purchases : "satar"
    purchases |o--o{ assets : "faturası"
    assets ||--o| computer_specs : "özellik"
    assets ||--o| printer_specs : "özellik"
    assets ||--o| network_device_specs : "özellik"
    assets ||--o| monitor_specs : "özellik"
    assets ||--o{ asset_location_history : "konum"
```

### Zimmet ve destek talebi

```mermaid
erDiagram
    employees ||--o{ assignments : "zimmetli"
    assets ||--o{ assignments : "geçmişi"
    employees ||--o{ support_tickets : "açar"
    assets |o--o{ support_tickets : "ilgili cihaz"
    support_tickets ||--o{ ticket_comments : "yorum"
    support_tickets ||--o{ ticket_status_history : "durum geçmişi"
    employees ||--o{ ticket_comments : "yazar"
```

### Bakım, arıza, bildirim ve denetim

```mermaid
erDiagram
    assets ||--o{ maintenance_records : "bakımı"
    maintenance_records ||--o{ maintenance_status_history : "durum geçmişi"
    assets ||--o{ fault_records : "arızası"
    support_tickets |o--o{ fault_records : "kaynağı"
    fault_records |o--o{ maintenance_records : "giderilir"
    support_tickets |o--o{ maintenance_records : "kaynağı"
    assets ||--o{ warranty_service_records : "servise gider"
    suppliers |o--o{ warranty_service_records : "servisi yapar"
    users ||--o{ notifications : "alır"
    users |o--o{ audit_logs : "işlemi yapar"
```

## Tabloların alanları

**PK** birincil anahtar · **FK** yabancı anahtar · **Tekil** aynı değer iki kez girilemez · Zorunlu = boş bırakılamaz

### Kişiler ve hesaplar

#### `departments`

Departmanlar.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `department_id` | integer | Evet | Departman numarası. **PK** |
| `name` | varchar(100) | Evet | Departman adı. **Tekil** |
| `description` | varchar(255) | Hayır | Açıklama |
| `is_active` | boolean | Evet | Aktif mi. Varsayılan: `true` |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |

#### `employees`

Tüm çalışanlar. Ayrılan çalışan silinmez, pasif yapılır.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `employee_id` | integer | Evet | Çalışan numarası. **PK** |
| `department_id` | integer | Evet | Departman. **FK** → `departments` |
| `first_name` | varchar(100) | Evet | Ad |
| `last_name` | varchar(100) | Evet | Soyad |
| `email` | varchar(255) | Evet | E-posta. **Tekil** |
| `phone` | varchar(30) | Hayır | Telefon |
| `job_title` | varchar(100) | Hayır | Unvan |
| `hire_date` | date | Evet | İşe giriş tarihi |
| `is_active` | boolean | Evet | Aktif mi. Varsayılan: `true` |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |
| `updated_at` | timestamptz | Evet | Son güncelleme zamanı |

#### `users`

Giriş hesabı ve rol. Giriş adı çalışanın e-postasıdır.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `user_id` | integer | Evet | Kullanıcı numarası. **PK** |
| `employee_id` | integer | Evet | Çalışan. **FK** → `employees` · **Tekil** |
| `password_hash` | varchar(100) | Evet | BCrypt ile özetlenmiş parola |
| `role` | varchar(20) | Evet | Kullanıcının rolü. Değerler: `ADMIN`, `IT_STAFF`, `EMPLOYEE` · Varsayılan: `EMPLOYEE` |
| `account_status` | varchar(20) | Evet | Hesap durumu. Değerler: `PENDING`, `ACTIVE`, `DISABLED` · Varsayılan: `PENDING` |
| `must_change_password` | boolean | Evet | Parola değişimi zorunlu mu. Varsayılan: `false` |
| `failed_login_attempts` | integer | Evet | Hatalı giriş sayısı. Varsayılan: `0` |
| `locked_until` | timestamptz | Hayır | Hesap kilidinin bitişi |
| `last_login_at` | timestamptz | Hayır | Son giriş zamanı |
| `password_reset_requested_at` | timestamptz | Hayır | Parola sıfırlama isteği zamanı (kullanılmıyor) |
| `approved_by_id` | integer | Hayır | Hesabı onaylayan Admin. **FK** → `users` |
| `approved_at` | timestamptz | Hayır | Onay zamanı |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |
| `updated_at` | timestamptz | Evet | Son güncelleme zamanı |

### Envanter

#### `asset_categories`

Cihaz türleri (dizüstü, yazıcı...) ve bakım aralığı.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `category_id` | integer | Evet | Kategori numarası. **PK** |
| `name` | varchar(100) | Evet | Kategori adı. **Tekil** |
| `spec_type` | varchar(20) | Evet | Teknik özellik türü. Değerler: `COMPUTER`, `PRINTER`, `NETWORK`, `MONITOR`, `NONE` |
| `maintenance_interval_days` | integer | Hayır | Periyodik bakım aralığı (gün) |

#### `assets`

Cihazların ana kartı.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `asset_id` | integer | Evet | Cihaz numarası. **PK** |
| `asset_tag` | varchar(30) | Evet | Demirbaş etiketi. **Tekil** |
| `category_id` | integer | Evet | Kategori. **FK** → `asset_categories` |
| `spec_type` | varchar(20) | Evet | Teknik özellik türü |
| `department_id` | integer | Hayır | Departman. **FK** → `departments` |
| `purchase_id` | integer | Hayır | Satın alma. **FK** → `purchases` |
| `brand` | varchar(100) | Evet | Marka |
| `model` | varchar(100) | Evet | Model |
| `serial_number` | varchar(100) | Hayır | Seri numarası. **Tekil** |
| `purchase_price` | numeric(12,2) | Hayır | Satın alma fiyatı |
| `warranty_start_date` | date | Hayır | Garanti başlangıcı |
| `warranty_end_date` | date | Hayır | Garanti bitişi |
| `physical_condition` | varchar(20) | Evet | Fiziksel durum. Değerler: `NEW`, `GOOD`, `FAIR`, `POOR`, `DAMAGED` · Varsayılan: `GOOD` |
| `status` | varchar(20) | Evet | Durum. Değerler: `AVAILABLE`, `ASSIGNED`, `IN_MAINTENANCE`, `FAULTY`, `RETIRED` · Varsayılan: `AVAILABLE` |
| `notes` | text | Hayır | Notlar |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |
| `updated_at` | timestamptz | Evet | Son güncelleme zamanı |

#### `computer_specs`

Bilgisayar teknik özellikleri.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `asset_id` | integer | Evet | Cihaz. **PK** · **FK** → `assets` |
| `spec_type` | varchar(20) | Evet | Teknik özellik türü |
| `computer_kind` | varchar(20) | Evet | Bilgisayar türü. Değerler: `LAPTOP`, `DESKTOP`, `SERVER` |
| `cpu` | varchar(100) | Hayır | İşlemci |
| `ram_gb` | integer | Hayır | RAM (GB) |
| `storage_gb` | integer | Hayır | Depolama (GB) |
| `storage_type` | varchar(10) | Hayır | Depolama türü. Değerler: `HDD`, `SSD`, `NVME` |
| `os_name` | varchar(50) | Hayır | İşletim sistemi |
| `os_version` | varchar(50) | Hayır | İşletim sistemi sürümü |

#### `printer_specs`

Yazıcı teknik özellikleri.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `asset_id` | integer | Evet | Cihaz. **PK** · **FK** → `assets` |
| `spec_type` | varchar(20) | Evet | Teknik özellik türü |
| `printer_type` | varchar(20) | Evet | Yazıcı türü. Değerler: `LASER`, `INKJET`, `DOT_MATRIX`, `MULTIFUNCTION` |
| `is_color` | boolean | Evet | Renkli mi. Varsayılan: `false` |
| `is_duplex` | boolean | Evet | Çift taraflı mı. Varsayılan: `false` |
| `ip_address` | inet | Hayır | IP adresi |

#### `network_device_specs`

Ağ cihazı teknik özellikleri.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `asset_id` | integer | Evet | Cihaz. **PK** · **FK** → `assets` |
| `spec_type` | varchar(20) | Evet | Teknik özellik türü |
| `device_type` | varchar(20) | Evet | Ağ cihazı türü. Değerler: `SWITCH`, `ROUTER`, `ACCESS_POINT`, `FIREWALL` |
| `port_count` | integer | Hayır | Port sayısı |
| `ip_address` | inet | Hayır | IP adresi |
| `mac_address` | macaddr | Hayır | MAC adresi |
| `firmware_version` | varchar(50) | Hayır | Yazılım sürümü |

#### `monitor_specs`

Monitör teknik özellikleri.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `asset_id` | integer | Evet | Cihaz. **PK** · **FK** → `assets` |
| `spec_type` | varchar(20) | Evet | Teknik özellik türü |
| `screen_size_inch` | numeric(4,1) | Evet | Ekran boyutu (inç) |
| `resolution` | varchar(20) | Hayır | Çözünürlük |
| `panel_type` | varchar(10) | Hayır | Panel türü. Değerler: `IPS`, `VA`, `TN`, `OLED` |

#### `asset_location_history`

Cihazın güncel ve eski konumları.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `location_id` | integer | Evet | Konum kaydı numarası. **PK** |
| `asset_id` | integer | Evet | Cihaz. **FK** → `assets` |
| `building` | varchar(100) | Evet | Bina |
| `floor` | varchar(20) | Hayır | Kat |
| `room` | varchar(50) | Hayır | Oda |
| `valid_from` | timestamptz | Evet | Konumun başlangıcı |
| `valid_to` | timestamptz | Hayır | Konumun bitişi (boş = güncel konum) |
| `changed_by_id` | integer | Evet | Değişikliği yapan çalışan. **FK** → `employees` |
| `note` | varchar(255) | Hayır | Not |

### Zimmet

#### `assignments`

Zimmet, iade ve devir geçmişi.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `assignment_id` | integer | Evet | Zimmet numarası. **PK** |
| `asset_id` | integer | Evet | Cihaz. **FK** → `assets` |
| `employee_id` | integer | Evet | Çalışan. **FK** → `employees` |
| `assigned_by_id` | integer | Evet | Teslim eden personel. **FK** → `employees` |
| `assigned_at` | timestamptz | Evet | Teslim zamanı |
| `delivery_condition` | varchar(20) | Evet | Teslimdeki fiziksel durum. Değerler: `NEW`, `GOOD`, `FAIR`, `POOR`, `DAMAGED` · Varsayılan: `GOOD` |
| `acknowledged_at` | timestamptz | Hayır | Çalışanın teslimi onayladığı an |
| `returned_at` | timestamptz | Hayır | İade zamanı (boş = aktif zimmet) |
| `returned_by_id` | integer | Hayır | İadeyi alan personel. **FK** → `employees` |
| `return_type` | varchar(20) | Hayır | İade türü. Değerler: `RETURN`, `TRANSFER` |
| `return_condition` | varchar(20) | Hayır | İadedeki fiziksel durum. Değerler: `NEW`, `GOOD`, `FAIR`, `POOR`, `DAMAGED` |
| `damage_description` | varchar(500) | Hayır | Hasar açıklaması |
| `notes` | varchar(255) | Hayır | Notlar |

### Destek talepleri

#### `support_tickets`

Destek talepleri.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `ticket_id` | integer | Evet | Destek talebi numarası. **PK** |
| `requester_id` | integer | Evet | Talebi açan çalışan. **FK** → `employees` |
| `asset_id` | integer | Hayır | Cihaz. **FK** → `assets` |
| `assigned_to_id` | integer | Hayır | Atanan BT personeli. **FK** → `employees` |
| `ticket_type` | varchar(20) | Evet | Talep türü. Değerler: `INCIDENT`, `REQUEST` |
| `category` | varchar(20) | Evet | Talep kategorisi. Değerler: `HARDWARE`, `SOFTWARE`, `NETWORK`, `OTHER` · Varsayılan: `OTHER` |
| `title` | varchar(200) | Evet | Başlık |
| `description` | text | Hayır | Açıklama |
| `priority` | varchar(20) | Evet | Öncelik. Değerler: `LOW`, `MEDIUM`, `HIGH`, `CRITICAL` · Varsayılan: `MEDIUM` |
| `status` | varchar(20) | Evet | Durum. Değerler: `OPEN`, `IN_PROGRESS`, `WAITING`, `RESOLVED`, `CLOSED` · Varsayılan: `OPEN` |
| `resolution_note` | varchar(1000) | Hayır | Çözüm / sonuç açıklaması |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |
| `resolved_at` | timestamptz | Hayır | Çözülme zamanı |
| `updated_at` | timestamptz | Evet | Son güncelleme zamanı |
| `updated_by_id` | integer | Evet | Son güncelleyen çalışan. **FK** → `employees` |

#### `ticket_comments`

Talep yorumları.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `comment_id` | bigint | Evet | Yorum numarası. **PK** |
| `ticket_id` | integer | Evet | Destek talebi. **FK** → `support_tickets` |
| `author_id` | integer | Evet | Yorumu yazan çalışan. **FK** → `employees` |
| `body` | varchar(2000) | Evet | Yorum metni |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |

#### `ticket_status_history`

Talebin durum geçmişi.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `history_id` | bigint | Evet | Geçmiş kaydı numarası. **PK** |
| `ticket_id` | integer | Evet | Destek talebi. **FK** → `support_tickets` |
| `old_status` | varchar(20) | Hayır | Eski durum (ilk kayıtta boş). Değerler: `OPEN`, `IN_PROGRESS`, `WAITING`, `RESOLVED`, `CLOSED` |
| `new_status` | varchar(20) | Evet | Yeni durum. Değerler: `OPEN`, `IN_PROGRESS`, `WAITING`, `RESOLVED`, `CLOSED` |
| `changed_by_id` | integer | Evet | Değişikliği yapan çalışan. **FK** → `employees` |
| `changed_at` | timestamptz | Evet | Değişiklik zamanı |

### Bakım ve arıza

#### `maintenance_records`

Bakım kayıtları.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `maintenance_id` | integer | Evet | Bakım numarası. **PK** |
| `asset_id` | integer | Evet | Cihaz. **FK** → `assets` |
| `ticket_id` | integer | Hayır | Destek talebi. **FK** → `support_tickets` |
| `fault_id` | integer | Hayır | Arıza kaydı. **FK** → `fault_records` |
| `maintenance_type` | varchar(20) | Evet | Bakım türü. Değerler: `PREVENTIVE`, `CORRECTIVE` |
| `status` | varchar(20) | Evet | Durum. Değerler: `PLANNED`, `IN_PROGRESS`, `WAITING`, `COMPLETED`, `CANCELLED` · Varsayılan: `PLANNED` |
| `scheduled_date` | date | Evet | Planlanan tarih |
| `started_date` | date | Hayır | Başlama tarihi |
| `completed_date` | date | Hayır | Tamamlanma tarihi |
| `assigned_to_id` | integer | Hayır | Atanan BT personeli. **FK** → `employees` |
| `cost` | numeric(12,2) | Hayır | Maliyet |
| `covered_by_warranty` | boolean | Evet | Garanti kapsamında mı. Varsayılan: `false` |
| `service_provider` | varchar(150) | Hayır | Servis sağlayıcı |
| `description` | text | Hayır | Açıklama |
| `parts_replaced` | varchar(500) | Hayır | Değişen parçalar |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |
| `updated_at` | timestamptz | Evet | Son güncelleme zamanı |
| `updated_by_id` | integer | Evet | Son güncelleyen çalışan. **FK** → `employees` |

#### `maintenance_status_history`

Bakımın durum geçmişi.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `history_id` | bigint | Evet | Geçmiş kaydı numarası. **PK** |
| `maintenance_id` | integer | Evet | Bakım kaydı. **FK** → `maintenance_records` |
| `old_status` | varchar(20) | Hayır | Eski durum (ilk kayıtta boş). Değerler: `PLANNED`, `IN_PROGRESS`, `WAITING`, `COMPLETED`, `CANCELLED` |
| `new_status` | varchar(20) | Evet | Yeni durum. Değerler: `PLANNED`, `IN_PROGRESS`, `WAITING`, `COMPLETED`, `CANCELLED` |
| `changed_by_id` | integer | Evet | Değişikliği yapan çalışan. **FK** → `employees` |
| `changed_at` | timestamptz | Evet | Değişiklik zamanı |

#### `fault_records`

Arıza kayıtları.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `fault_id` | integer | Evet | Arıza numarası. **PK** |
| `asset_id` | integer | Evet | Cihaz. **FK** → `assets` |
| `ticket_id` | integer | Hayır | Destek talebi. **FK** → `support_tickets` |
| `reported_by_id` | integer | Evet | Arızayı bildiren çalışan. **FK** → `employees` |
| `fault_type` | varchar(20) | Evet | Arıza türü. Değerler: `HARDWARE`, `SOFTWARE`, `NETWORK`, `OTHER` · Varsayılan: `HARDWARE` |
| `severity` | varchar(20) | Evet | Önem derecesi. Değerler: `LOW`, `MEDIUM`, `HIGH`, `CRITICAL` · Varsayılan: `MEDIUM` |
| `description` | text | Evet | Açıklama |
| `cause` | varchar(500) | Hayır | Arızanın nedeni |
| `action_taken` | varchar(500) | Hayır | Yapılan işlem |
| `status` | varchar(20) | Evet | Durum. Değerler: `OPEN`, `INVESTIGATING`, `RESOLVED`, `UNRESOLVED` · Varsayılan: `OPEN` |
| `reported_at` | timestamptz | Evet | Bildirilme zamanı |
| `resolved_at` | timestamptz | Hayır | Çözülme zamanı |
| `resolution_note` | varchar(1000) | Hayır | Çözüm / sonuç açıklaması |
| `updated_at` | timestamptz | Evet | Son güncelleme zamanı |

### Bildirim

#### `notifications`

Uygulama içi bildirimler.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `notification_id` | bigint | Evet | Bildirim numarası. **PK** |
| `recipient_id` | integer | Evet | Bildirimi alan kullanıcı. **FK** → `users` |
| `notification_type` | varchar(30) | Evet | Bildirim türü. Değerler: `WARRANTY_EXPIRING`, `MAINTENANCE_UPCOMING`, `MAINTENANCE_OVERDUE`, `TICKET_ASSIGNED`, `TICKET_STATUS_CHANGED`, `ASSET_ASSIGNED`, `GENERAL` |
| `severity` | varchar(10) | Evet | Önem derecesi. Değerler: `INFO`, `WARNING`, `CRITICAL` · Varsayılan: `INFO` |
| `title` | varchar(200) | Evet | Başlık |
| `message` | varchar(1000) | Hayır | Bildirim metni |
| `asset_id` | integer | Hayır | Cihaz. **FK** → `assets` |
| `ticket_id` | integer | Hayır | Destek talebi. **FK** → `support_tickets` |
| `maintenance_id` | integer | Hayır | Bakım kaydı. **FK** → `maintenance_records` |
| `dedup_key` | varchar(150) | Hayır | Aynı bildirimin tekrarını önleyen anahtar |
| `is_read` | boolean | Evet | Okundu mu. Varsayılan: `false` |
| `read_at` | timestamptz | Hayır | Okunma zamanı |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |

### Yalnızca backend tarafında kullanılanlar

#### `suppliers`

Tedarikçiler.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `supplier_id` | integer | Evet | Tedarikçi numarası. **PK** |
| `name` | varchar(150) | Evet | Firma adı. **Tekil** |
| `contact_name` | varchar(100) | Hayır | İlgili kişi |
| `phone` | varchar(30) | Hayır | Telefon |
| `email` | varchar(255) | Hayır | E-posta |
| `address` | varchar(255) | Hayır | Adres |
| `is_active` | boolean | Evet | Aktif mi. Varsayılan: `true` |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |

#### `purchases`

Satın alma ve fatura bilgisi.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `purchase_id` | integer | Evet | Satın alma numarası. **PK** |
| `supplier_id` | integer | Evet | Tedarikçi. **FK** → `suppliers` |
| `invoice_number` | varchar(50) | Evet | Fatura numarası |
| `purchase_date` | date | Evet | Satın alma tarihi |
| `notes` | varchar(255) | Hayır | Notlar |
| `created_by_id` | integer | Evet | Kaydı açan çalışan. **FK** → `employees` |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |

#### `warranty_service_records`

Garanti servisine gönderim kayıtları.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `warranty_service_id` | integer | Evet | Garanti servis kaydı numarası. **PK** |
| `asset_id` | integer | Evet | Cihaz. **FK** → `assets` |
| `ticket_id` | integer | Hayır | Destek talebi. **FK** → `support_tickets` |
| `supplier_id` | integer | Hayır | Tedarikçi. **FK** → `suppliers` |
| `sent_date` | date | Evet | Servise gönderim tarihi |
| `returned_date` | date | Hayır | Servisten dönüş tarihi |
| `status` | varchar(20) | Evet | Durum. Değerler: `SENT`, `COMPLETED`, `REJECTED` · Varsayılan: `SENT` |
| `covered_by_warranty` | boolean | Evet | Garanti kapsamında mı. Varsayılan: `true` |
| `cost` | numeric(12,2) | Hayır | Maliyet |
| `issue_description` | text | Evet | Sorun açıklaması |
| `result_note` | varchar(1000) | Hayır | Servis sonucu |
| `created_by_id` | integer | Evet | Kaydı açan çalışan. **FK** → `employees` |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |

#### `audit_logs`

Kim, ne zaman, neyi değiştirdi kaydı.

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `audit_id` | bigint | Evet | Denetim kaydı numarası. **PK** |
| `actor_user_id` | integer | Hayır | İşlemi yapan kullanıcı (boş = sistem). **FK** → `users` |
| `action` | varchar(30) | Evet | İşlem türü. Değerler: `CREATE`, `UPDATE`, `DEACTIVATE`, `STATUS_CHANGE`, `ASSIGN`, `RETURN`, `LOGIN_SUCCESS`, `LOGIN_FAILED`, `PASSWORD_RESET`, `ROLE_CHANGE` |
| `entity_type` | varchar(50) | Evet | Etkilenen tablo |
| `entity_id` | bigint | Hayır | Etkilenen kaydın numarası |
| `old_values` | jsonb | Hayır | Eski değerler |
| `new_values` | jsonb | Hayır | Yeni değerler |
| `ip_address` | inet | Hayır | IP adresi |
| `created_at` | timestamptz | Evet | Oluşturulma zamanı |

## Veri bütünlüğü kuralları

Kurallar yalnızca uygulamada değil, veritabanında da zorlanır. Böylece hatalı bir istek gelse bile veri bozulmaz.

| Kural | Nasıl sağlanıyor? |
|---|---|
| Bir cihaz aynı anda en fazla bir kişide olur | `assignments` üzerinde kısmi tekil indeks (`returned_at` boş olan kayıtlar) |
| Bir cihazın aynı anda en fazla bir açık bakımı olur | `maintenance_records` üzerinde kısmi tekil indeks |
| Bir cihazın tek güncel konumu olur | `asset_location_history` üzerinde kısmi tekil indeks |
| Her çalışanın en fazla bir hesabı olur | `users.employee_id` tekil |
| Cihaz durumu zimmet ve bakımla uyumlu kalır | Trigger: zimmetlenince `ASSIGNED`, iadede `AVAILABLE`, bakım başlayınca `IN_MAINTENANCE` |
| Yalnızca geçerli durum geçişleri yapılır | Trigger (aşağıdaki geçişler) |
| Hasarlı iadede açıklama zorunludur | `CHECK` kısıtı |
| Çözülen veya kapatılan talepte açıklama zorunludur | `CHECK` kısıtı |
| Durum geçmişleri ve denetim kaydı değiştirilemez | Trigger: `UPDATE` ve `DELETE` reddedilir |
| Bağlı kaydı olan kayıt silinemez | Bütün FK'ler `ON DELETE RESTRICT` |

### Durum geçişleri

**Destek talebi:**

```mermaid
stateDiagram-v2
    [*] --> OPEN
    OPEN --> IN_PROGRESS
    OPEN --> CLOSED
    IN_PROGRESS --> WAITING
    IN_PROGRESS --> RESOLVED
    IN_PROGRESS --> CLOSED
    WAITING --> IN_PROGRESS
    WAITING --> CLOSED
    RESOLVED --> CLOSED
```

**Bakım:**

```mermaid
stateDiagram-v2
    [*] --> PLANNED
    PLANNED --> IN_PROGRESS
    PLANNED --> CANCELLED
    IN_PROGRESS --> WAITING
    IN_PROGRESS --> COMPLETED
    IN_PROGRESS --> CANCELLED
    WAITING --> IN_PROGRESS
    WAITING --> COMPLETED
    WAITING --> CANCELLED
```

Mobil uygulama yalnızca geçerli olan sonraki durumları gösterir. Son kontrol yine backend ve veritabanındadır.

## CRUD ve silme politikası

| Grup | Tablolar | Silme |
|---|---|---|
| Gerçekten silinebilen | `ticket_comments`, `notifications` | Kullanıcı kendi kaydını siler; `ADMIN` herkesin yorumunu silebilir (FR-33, FR-44) |
| Silinmeyen, durumu değişen | `employees`, `users`, `assets`, `assignments`, `support_tickets`, `maintenance_records`, `fault_records`, `warranty_service_records`, `asset_location_history` | Trigger silmeyi reddeder; kayıt pasif, emekli, kapalı veya iptal yapılır |
| Değiştirilemeyen geçmiş | `ticket_status_history`, `maintenance_status_history`, `audit_logs` | Güncelleme ve silme yasak |
| Tanım tabloları | `departments`, `asset_categories`, `suppliers`, `purchases`, teknik özellik tabloları | API'de silme ucu yok |

Test veritabanında denendi: yorum ve bildirim silinebiliyor; cihaz ve denetim kaydı silme isteği reddediliyor.

## Mobil için gereken değişiklikler

**Yeni tablo veya alan gerekmiyor.** Silme için yalnızca iki yeni API ucu eklendi, Adım 4a (`06-authentication-authorization.md`).

Dikkat edilecek nokta: bakım ve garanti hatırlatmaları her gün otomatik üretilir. Kullanıcı böyle bir bildirimi silerse
ve iş hâlâ yapılmadıysa bildirim ertesi gün **yeniden oluşur**. Bu davranış korundu, çünkü hatırlatma konusu hâlâ geçerlidir.
Nedeni Yardım'da yazar ("Sildiğim hatırlatma neden yeniden geldi?").
