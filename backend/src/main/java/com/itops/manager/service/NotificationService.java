package com.itops.manager.service;

import com.itops.manager.dto.NotificationDtos.AuditItem;
import com.itops.manager.dto.NotificationDtos.GenerateResult;
import com.itops.manager.dto.NotificationDtos.NotificationItem;
import com.itops.manager.dto.NotificationDtos.UnreadCount;
import com.itops.manager.dto.PageResponse;
import com.itops.manager.entity.AuditAction;
import com.itops.manager.exception.ApiException;
import com.itops.manager.repository.query.NotificationQueryRepository;
import com.itops.manager.security.AuthenticatedUser;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.Pageable;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * Bildirim merkezi ve denetim kayıtları.
 *  - Her kullanıcı yalnızca kendi bildirimlerini görür / okundu yapar / siler (recipient_id = oturumdaki kullanıcı).
 *  - Zamana bağlı bildirimler (garanti 60/30 gün, bakım) her gün fn_generate_due_notifications ile üretilir
 *    (@Scheduled, cron: app.notifications.cron; ayrıca sunucu açılınca, bkz. SchedulingConfig). Sistem günde bir kez
 *    üretir. Fonksiyon idempotent olduğu için tekrar çalışması zararsızdır.
 *  - ADMIN sunum için üretimi elle tetikleyebilir (audit'e yazılır).
 *  - Denetim kayıtları yalnızca ADMIN tarafından okunur; değiştirilemez (DB trigger).
 */
@Service
public class NotificationService {

    private static final Logger log = LoggerFactory.getLogger(NotificationService.class);

    private final NotificationQueryRepository q;
    private final AuditLogService audit;

    public NotificationService(NotificationQueryRepository q, AuditLogService audit) {
        this.q = q;
        this.audit = audit;
    }

    @Transactional(readOnly = true)
    public PageResponse<NotificationItem> list(AuthenticatedUser caller, Boolean unread, String severity, String type,
                                               Pageable pageable) {
        return q.list(caller.userId(), unread, severity, type, pageable);
    }

    @Transactional(readOnly = true)
    public UnreadCount unread(AuthenticatedUser caller) {
        return new UnreadCount(q.unreadCount(caller.userId()));
    }

    @Transactional
    public UnreadCount markRead(AuthenticatedUser caller, Long id) {
        if (!q.belongsTo(id, caller.userId())) {
            throw ApiException.notFound("Bildirim bulunamadı: " + id);   // başkasının bildirimi de 404 (varlığı gizlenir)
        }
        q.markRead(id, caller.userId());
        return unread(caller);
    }

    @Transactional
    public UnreadCount markAllRead(AuthenticatedUser caller) {
        q.markAllRead(caller.userId());
        return new UnreadCount(0);
    }

    /**
     * Bildirim silme (FR-44): yalnızca alıcı. Başkasının bildirimi de 404 (varlığı gizlenir).
     * Silinen garanti/bakım hatırlatması, konu hâlâ geçerliyse sonraki günlük üretimde yeniden oluşur.
     */
    @Transactional
    public void delete(AuthenticatedUser caller, Long id) {
        if (q.delete(id, caller.userId()) == 0) {
            throw ApiException.notFound("Bildirim bulunamadı: " + id);
        }
    }

    /** ADMIN: elle üretim (sunum/test için). */
    @Transactional
    public GenerateResult generateNow(AuthenticatedUser caller) {
        int n = q.generateDue();
        audit.record(caller.userId(), AuditAction.CREATE, "notifications", null, null,
                Map.of("trigger", "MANUAL", "created", n));
        return new GenerateResult(n);
    }

    /**
     * Günlük sistem üretimi (actor_user_id NULL = sistem). 07.00 görevi ve sunucunun açılışı aynı metodu çağırır.
     * Bugün zaten üretildiyse hiçbir şey yapmaz ve 0 döner: ücretsiz sunucu günde birçok kez uyanır; kullanıcının
     * sildiği hatırlatma aynı gün geri gelmemeli, denetim kaydı da şişmemelidir.
     */
    @Scheduled(cron = "${app.notifications.cron:0 0 7 * * *}")
    @Transactional
    public int generateDaily() {
        if (q.systemGeneratedToday()) {
            return 0;
        }
        int n = q.generateDue();
        audit.record(null, AuditAction.CREATE, "notifications", null, null, Map.of("trigger", "SCHEDULED", "created", n));
        log.info("Zamanlanmis bildirim uretimi: {} yeni bildirim", n);
        return n;
    }

    @Transactional(readOnly = true)
    public PageResponse<AuditItem> audit(Integer actor, String action, String entity, Long entityId, LocalDate from,
                                         LocalDate to, Pageable pageable) {
        return q.audit(actor, action, entity, entityId, from, to, pageable);
    }

    @Transactional(readOnly = true)
    public List<String> auditEntityTypes() {
        return q.auditEntityTypes();
    }
}
