package group2d.promo_graud.modules.rules.engine.strategy;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Component;

import group2d.promo_graud.modules.orders.entity.Order;
import group2d.promo_graud.modules.orders.entity.OrderItem;
import group2d.promo_graud.modules.rules.RuleCampaign;
import group2d.promo_graud.modules.rules.enums.RuleCampaignErrorCode;
import group2d.promo_graud.modules.rules.enums.TypeOfRule;
import group2d.promo_graud.shared.exception.AppException;

@Component
public class BuyXGetYStrategy implements RuleStrategy {
    // Tính tiền giảm giá cho chương trình mua X tặng Y
    // đọc payload x_product, y_product -> kiểm tra thiếu dữ liệu -> tìm X trong đơn và đủ số lượng
    // -> tính số set và số Y được tặng -> tìm Y trong đơn -> giảm = giá Y x số lượng tặng
    @Override
    @SuppressWarnings("unchecked")
    public BigDecimal calculateDiscount(Order order, RuleCampaign rule) {
        Map<String, Object> payload = rule.getPayload();

        Map<String, Object> xProduct = (Map<String, Object>) payload.get("x_product");
        Map<String, Object> yProduct = (Map<String, Object>) payload.get("y_product");

        if (xProduct == null || yProduct == null) {
            throw new AppException(RuleCampaignErrorCode.MISSING_PAYLOAD);
        }

        Number xProductId = (Number) xProduct.get("product_id");
        Number xProductQuantity = (Number) xProduct.get("product_quantity");
        Number yProductId = (Number) yProduct.get("product_id");
        Number yProductQuantity = (Number) yProduct.get("product_quantity");
        if (xProductId == null
                || xProductQuantity == null
                || yProductId == null
                || yProductQuantity == null) {
            throw new AppException(RuleCampaignErrorCode.MISSING_PAYLOAD);
        }

        Integer xId = xProductId.intValue();
        Integer xQuantity = xProductQuantity.intValue();
        Integer yId = yProductId.intValue();
        Integer yQuantity = yProductQuantity.intValue();

        if (xQuantity <= 0 || yQuantity <= 0) {
            return BigDecimal.ZERO;
        }

        List<OrderItem> orderItems = order.getItems();

        OrderItem productBuy =
                orderItems.stream()
                        .filter(item -> item.getProduct().getId().equals(xId))
                        .findFirst()
                        .orElse(null);

        if (productBuy == null || productBuy.getQuantity() < xQuantity) {
            throw new AppException(RuleCampaignErrorCode.RULE_NOT_ELIGIBLE);
        }

        int sets = productBuy.getQuantity() / xQuantity;
        int totalFree = sets * yQuantity;

        OrderItem yInOrderItems =
                orderItems.stream()
                        .filter(item -> item.getProduct().getId().equals(yId))
                        .findFirst()
                        .orElse(null);

        if (yInOrderItems == null) {
            throw new AppException(RuleCampaignErrorCode.RULE_NOT_ELIGIBLE);
        }

        int actualFree = Math.min(totalFree, yInOrderItems.getQuantity());
        BigDecimal result = yInOrderItems.getPrice().multiply(new BigDecimal(actualFree));

        return result;
    }

    @Override
    public TypeOfRule getRuleType() {
        return TypeOfRule.BUY_X_GET_Y;
    }
}
