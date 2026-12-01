package group2d.promo_graud.modules.fraud;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import lombok.RequiredArgsConstructor;

import group2d.promo_graud.shared.dto.ApiResponse;
import group2d.promo_graud.shared.dto.PaginatedResponse;
import io.swagger.v3.oas.annotations.tags.Tag;

@Tag(name = "Fraud", description = "Quản lý log gian lận và thống kê fraud cho admin")
@RestController
@RequestMapping("/api/v1/fraud-logs")
@RequiredArgsConstructor
public class FraudController {

    private final FraudLogService fraudLogService;

    @GetMapping
    public ResponseEntity<PaginatedResponse<FraudLogResponse>> getLogs(
            @RequestParam(required = false) FraudReason reason,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(name = "page_size", defaultValue = "20") int pageSize) {
        return ResponseEntity.ok(fraudLogService.getLogs(reason, page, pageSize));
    }

    @GetMapping("/stats")
    public ResponseEntity<ApiResponse<FraudStatsResponse>> getStats() {
        return ResponseEntity.ok(
                ApiResponse.<FraudStatsResponse>builder()
                        .code(1000)
                        .message("Lấy thống kê fraud thành công")
                        .result(fraudLogService.getStats())
                        .build());
    }
}
