package group2d.promo_graud.modules.voucher.component.distribute;

import java.time.Instant;

import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import com.fasterxml.jackson.annotation.JsonProperty;

@Service
public class GoogleOAuthTokenService {

    private static final String TOKEN_URI = "https://oauth2.googleapis.com/token";

    private static final long EXPIRY_BUFFER_SECONDS = 60;

    private final GoogleOAuthProperties properties;
    private final RestClient restClient;

    private String cachedAccessToken;
    private Instant expiresAt = Instant.EPOCH;

    public GoogleOAuthTokenService(
            GoogleOAuthProperties properties, RestClient.Builder restClientBuilder) {

        this.properties = properties;
        this.restClient = restClientBuilder.build();
    }

    public synchronized String getAccessToken() {
        if (cachedAccessToken != null && Instant.now().isBefore(expiresAt)) {
            return cachedAccessToken;
        }

        return refreshAccessToken();
    }

    private String refreshAccessToken() {
        MultiValueMap<String, String> form = new LinkedMultiValueMap<>();

        form.add("client_id", properties.getClientId());
        form.add("client_secret", properties.getClientSecret());
        form.add("refresh_token", properties.getRefreshToken());
        form.add("grant_type", "refresh_token");

        try {
            GoogleTokenResponse response =
                    restClient
                            .post()
                            .uri(TOKEN_URI)
                            .contentType(MediaType.APPLICATION_FORM_URLENCODED)
                            .body(form)
                            .retrieve()
                            .body(GoogleTokenResponse.class);

            if (response == null
                    || response.accessToken() == null
                    || response.accessToken().isBlank()) {
                throw new IllegalStateException("Google không trả về Access Token hợp lệ.");
            }

            cachedAccessToken = response.accessToken();

            long cacheSeconds = Math.max(1, response.expiresIn() - EXPIRY_BUFFER_SECONDS);

            expiresAt = Instant.now().plusSeconds(cacheSeconds);

            return cachedAccessToken;

        } catch (RestClientResponseException ex) {
            String responseBody = ex.getResponseBodyAsString();

            if (responseBody.contains("invalid_grant")) {
                throw new IllegalStateException(
                        "Google Refresh Token không còn hợp lệ hoặc đã hết hạn. "
                                + "Cần cấp quyền OAuth lại bằng Google OAuth Playground.");
            }

            throw new IllegalStateException(
                    "Không thể lấy Google Access Token. "
                            + "Kiểm tra OAuth credentials và cấu hình Google Cloud.",
                    ex);
        }
    }

    private record GoogleTokenResponse(
            @JsonProperty("access_token") String accessToken,
            @JsonProperty("expires_in") long expiresIn) {}
}
