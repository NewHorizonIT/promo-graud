package group2d.promo_graud.modules.fraud;

import java.time.LocalDateTime;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

import group2d.promo_graud.shared.dto.PaginatedResponse;

@Slf4j
@Service
@RequiredArgsConstructor
public class FraudLogService {

    private final FraudLogRepository repository;

    @Async("fraudLogExecutor")
    public void logAsync(
            Integer userId,
            String ip,
            String fingerprint,
            FraudReason reason,
            LocalDateTime blockedAt) {
        try {
            repository.save(
                    FraudLog.builder()
                            .userId(userId)
                            .ipAddress(ip)
                            .deviceFingerprint(fingerprint)
                            .reason(reason)
                            .blockedAt(blockedAt)
                            .build());
        } catch (Exception e) {
            log.warn("Cannot write fraud_log (user={}, reason={})", userId, reason, e);
        }
    }

    public PaginatedResponse<FraudLogResponse> getLogs(FraudReason reason, int page, int pageSize) {
        Pageable pageable =
                PageRequest.of(page - 1, pageSize, Sort.by(Sort.Direction.DESC, "blockedAt"));

        Page<FraudLog> result =
                reason != null
                        ? repository.findByReason(reason, pageable)
                        : repository.findAll(pageable);

        List<FraudLogResponse> content =
                result.getContent().stream().map(FraudLogResponse::fromEntity).toList();

        return PaginatedResponse.<FraudLogResponse>builder()
                .data(content)
                .page(page)
                .size(pageSize)
                .totalItems(result.getTotalElements())
                .totalPages(result.getTotalPages())
                .build();
    }

    public FraudStatsResponse getStats() {
        long total = repository.count();

        Map<String, Long> byReason = new HashMap<>();
        for (FraudReason r : FraudReason.values()) {
            byReason.put(r.name(), 0L);
        }
        for (Object[] row : repository.countGroupByReason()) {
            FraudReason r = (FraudReason) row[0];
            Long count = (Long) row[1];
            byReason.put(r.name(), count);
        }

        return FraudStatsResponse.builder().totalBlocked(total).byReason(byReason).build();
    }
}
