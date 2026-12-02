package group2d.promo_graud.modules.fraud;

public enum FraudReason {
    DEVICE_REUSED,
    IP_LIMIT_EXCEEDED,
    USER_REUSED,
    MULTI_ACCOUNT_DEVICE,

    // Legacy values từ dữ liệu cũ trong DB
    RATE_LIMIT,
    MULTI_ACCOUNT,
    VPN_DETECTED,
    BOT_DETECTED
}
