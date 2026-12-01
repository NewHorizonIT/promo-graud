package group2d.promo_graud.modules.voucher.repository;

import java.time.LocalDateTime;
import java.util.Collection;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import group2d.promo_graud.modules.orders.OrderStatus;
import group2d.promo_graud.modules.voucher.entity.VoucherRedemption;

@Repository
public interface VoucherRedemptionRepository extends JpaRepository<VoucherRedemption, Integer> {
    // Số lần user đã dùng voucher này
    @Query(
            "SELECT COUNT(r) FROM VoucherRedemption r "
                    + "WHERE r.user.id = :userId AND r.voucher.id = :voucherId "
                    + "AND r.statusOfOrder IN :statuses")
    long countByUser(
            @Param("userId") Integer userId,
            @Param("voucherId") Integer voucherId,
            @Param("statuses") Collection<OrderStatus> statuses);

    // Số lần thiết bị này đã dùng voucher này (kể cả bằng tài khoản khác)
    @Query(
            "SELECT COUNT(r) FROM VoucherRedemption r "
                    + "WHERE r.voucher.id = :voucherId AND r.deviceFingerprint = :fp "
                    + "AND r.statusOfOrder IN :statuses")
    long countByDevice(
            @Param("voucherId") Integer voucherId,
            @Param("fp") String fingerprint,
            @Param("statuses") Collection<OrderStatus> statuses);

    // Số tài khoản khác nhau trên cùng thiết bị cho voucher này kể từ mốc thời gian
    @Query(
            "SELECT COUNT(DISTINCT r.user.id) FROM VoucherRedemption r "
                    + "WHERE r.deviceFingerprint = :fp AND r.user.id <> :userId "
                    + "AND r.voucher.id = :voucherId "
                    + "AND r.order.createdAt > :since")
    long countOtherUsersOnDevice(
            @Param("fp") String fingerprint,
            @Param("userId") Integer userId,
            @Param("voucherId") Integer voucherId,
            @Param("since") LocalDateTime since);

    Optional<VoucherRedemption> findByOrderId(Integer orderId);

    // Số lần redeem từ một IP kể từ mốc thời gian
    @Query(
            "SELECT COUNT(r) FROM VoucherRedemption r "
                    + "WHERE r.ipAddress = :ip AND r.statusOfOrder IN :statuses "
                    + "AND r.order.createdAt > :since")
    long countByIpSince(
            @Param("ip") String ip,
            @Param("statuses") Collection<OrderStatus> statuses,
            @Param("since") LocalDateTime since);
}
