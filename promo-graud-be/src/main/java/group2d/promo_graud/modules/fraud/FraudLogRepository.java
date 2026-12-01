package group2d.promo_graud.modules.fraud;

import java.util.List;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface FraudLogRepository extends JpaRepository<FraudLog, Integer> {

    Page<FraudLog> findByReason(FraudReason reason, Pageable pageable);

    @Query("SELECT f.reason, COUNT(f) FROM FraudLog f GROUP BY f.reason")
    List<Object[]> countGroupByReason();
}
