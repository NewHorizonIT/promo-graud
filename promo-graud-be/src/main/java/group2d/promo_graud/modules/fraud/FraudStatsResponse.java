package group2d.promo_graud.modules.fraud;

import java.util.Map;

import com.fasterxml.jackson.annotation.JsonProperty;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FraudStatsResponse {

    @JsonProperty("total_blocked")
    private long totalBlocked;

    @JsonProperty("by_reason")
    private Map<String, Long> byReason;
}
