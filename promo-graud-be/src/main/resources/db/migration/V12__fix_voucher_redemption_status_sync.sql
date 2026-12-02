-- V12: Sync voucher_redemption.status_of_order with the actual order status.
-- Orders updated to SUCCESS/FAILED/CANCELLED before OrderService was patched
-- (session fix) still had status_of_order = 'PENDING', causing analytics to
-- return 0 for revenue, discount, top-users, and timeline.

UPDATE voucher_redemption vr
SET status_of_order = o.status
FROM "order" o
WHERE vr.order_id = o.id
  AND vr.status_of_order != o.status;
