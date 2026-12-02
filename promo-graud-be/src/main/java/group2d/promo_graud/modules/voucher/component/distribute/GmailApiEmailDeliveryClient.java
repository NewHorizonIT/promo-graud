package group2d.promo_graud.modules.voucher.component.distribute;

import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.Map;
import java.util.Properties;

import jakarta.mail.Message;
import jakarta.mail.Session;
import jakarta.mail.internet.InternetAddress;
import jakarta.mail.internet.MimeMessage;

import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import lombok.RequiredArgsConstructor;

@Component
@RequiredArgsConstructor
public class GmailApiEmailDeliveryClient implements EmailDeliveryClient {

    private static final String GMAIL_SEND_URI =
            "https://gmail.googleapis.com/gmail/v1/users/me/messages/send";

    private final GoogleOAuthTokenService tokenService;
    private final GoogleOAuthProperties properties;
    private final RestClient restClient;

    @Override
    public void send(String toEmail, String subject, String htmlContent) {
        try {
            String accessToken = tokenService.getAccessToken();

            MimeMessage mimeMessage = createMimeMessage(toEmail, subject, htmlContent);

            String rawMessage = encodeMimeMessage(mimeMessage);

            restClient
                    .post()
                    .uri(GMAIL_SEND_URI)
                    .contentType(MediaType.APPLICATION_JSON)
                    .headers(headers -> headers.setBearerAuth(accessToken))
                    .body(Map.of("raw", rawMessage))
                    .retrieve()
                    .toBodilessEntity();

        } catch (RestClientResponseException ex) {
            throw new IllegalStateException(
                    "Gmail API gửi email thất bại. HTTP status: " + ex.getStatusCode(), ex);
        } catch (Exception ex) {
            throw new IllegalStateException("Không thể tạo hoặc gửi email qua Gmail API.", ex);
        }
    }

    private MimeMessage createMimeMessage(String toEmail, String subject, String htmlContent)
            throws Exception {

        Session session = Session.getInstance(new Properties());
        MimeMessage message = new MimeMessage(session);

        message.setFrom(
                new InternetAddress(
                        properties.getSenderEmail(),
                        "Hệ thống PromoGuard",
                        StandardCharsets.UTF_8.name()));

        message.setRecipients(Message.RecipientType.TO, InternetAddress.parse(toEmail, true));

        message.setSubject(subject, StandardCharsets.UTF_8.name());

        message.setContent(htmlContent, "text/html; charset=UTF-8");

        message.saveChanges();

        return message;
    }

    private String encodeMimeMessage(MimeMessage message) throws Exception {
        ByteArrayOutputStream outputStream = new ByteArrayOutputStream();

        message.writeTo(outputStream);

        return Base64.getUrlEncoder().withoutPadding().encodeToString(outputStream.toByteArray());
    }
}
