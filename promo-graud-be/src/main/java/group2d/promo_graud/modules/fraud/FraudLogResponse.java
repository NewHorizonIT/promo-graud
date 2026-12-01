package group2d.promo_graud.modules.fraud;

import java.time.LocalDateTime;

import com.fasterxml.jackson.annotation.JsonProperty;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudLogResponse {

    private Integer id;

    @JsonProperty("user_id")
    private Integer userId;

    @JsonProperty("ip_address")
    private String ipAddress;

    @JsonProperty("device_fingerprint")
    private String deviceFingerprint;

    private FraudReason reason;

    @JsonProperty("voucher_code")
    private String voucherCode;

    @JsonProperty("created_at")
    private LocalDateTime createdAt;

    public static FraudLogResponse fromEntity(FraudLog log) {
        return FraudLogResponse.builder()
                .id(log.getId())
                .userId(log.getUserId())
                .ipAddress(log.getIpAddress())
                .deviceFingerprint(log.getDeviceFingerprint())
                .reason(log.getReason())
                .voucherCode(null)
                .createdAt(log.getBlockedAt())
                .build();
    }
}
