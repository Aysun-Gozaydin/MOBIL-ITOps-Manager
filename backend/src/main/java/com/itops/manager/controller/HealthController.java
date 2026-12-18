package com.itops.manager.controller;

import com.itops.manager.dto.HealthResponse;
import com.itops.manager.service.HealthService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

/**
 * Sağlık kontrolleri (kimlik doğrulama gerekmez):
 * - GET /api/health: uygulama ve veritabanı bağlantısının çalıştığını gösterir (mobil uygulamanın uyanma kontrolü).
 * - GET /api/health/live: yalnızca uygulamanın ayakta olduğunu gösterir, veritabanına GİTMEZ (Render'ın sağlık kontrolü).
 */
@RestController
@RequestMapping("/api/health")
public class HealthController {

    private final HealthService healthService;

    public HealthController(HealthService healthService) {
        this.healthService = healthService;
    }

    @GetMapping
    public HealthResponse health() {
        return healthService.check();
    }

    /** Veritabanına gitmez: Neon'un uyanması veya kısa kesintisi Render'ın sunucuyu yeniden başlatmasına yol açmasın. */
    @GetMapping("/live")
    public Map<String, String> live() {
        return Map.of("status", "UP");
    }
}
