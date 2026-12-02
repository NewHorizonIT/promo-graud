package group2d.promo_graud.modules.voucher.component.distribute;

public interface EmailDeliveryClient {

    void send(String toEmail, String subject, String htmlContent);
}
