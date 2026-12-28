package com.tksolutions.astraguard.controller;

import com.tksolutions.astraguard.dto.KpiResponseDTO;
import com.tksolutions.astraguard.service.StatsService;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/stats")
@CrossOrigin(origins = "*")
public class StatsController {

    private final StatsService service;

    public StatsController(StatsService service) {
        this.service = service;
    }

    @GetMapping("/kpis")
    public KpiResponseDTO getKpis() {
        return service.getKpis();
    }
}