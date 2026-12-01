-- V11: Demo seed data — PromoGuard end-of-semester presentation
-- Covers all 5 rule types, 6 campaigns, 40 orders, fraud/distribution logs

BEGIN;

-- ══════════════════════════════════════════════════════════════════════
-- 1. CAMPAIGNS  (IDs 3-8)
--    ENDED | ACTIVE × 4 | UPCOMING — đủ 3 trạng thái cho dashboard
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO campaign (id, name, start_time, end_time, promotion_budget, status) VALUES
(3, 'Khai Trương Mùa Thu 2025',
    NOW() - INTERVAL '45 days', NOW() - INTERVAL '15 days',
    80000000.00, 'ENDED'),
(4, 'Flash Sale 11.11 🔥',
    NOW() - INTERVAL '5 days',  NOW() + INTERVAL '7 days',
    200000000.00, 'ACTIVE'),
(5, 'Chào Xuân Bính Ngọ 2026',
    NOW() + INTERVAL '30 days', NOW() + INTERVAL '45 days',
    120000000.00, 'UPCOMING'),
(6, 'Ưu Đãi Khách Hàng Vàng',
    NOW() - INTERVAL '10 days', NOW() + INTERVAL '20 days',
    50000000.00, 'ACTIVE'),
(7, 'Mua 2 Tặng 1 Thời Trang',
    NOW() - INTERVAL '20 days', NOW() + INTERVAL '10 days',
    30000000.00, 'ACTIVE'),
(8, 'Siêu Giảm Tiered — Càng Mua Càng Lời',
    NOW() - INTERVAL '15 days', NOW() + INTERVAL '15 days',
    150000000.00, 'ACTIVE')
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 2. RULES  (IDs 3-8) — đủ 5 loại rule: PERCENTAGE, FIXED_AMOUNT,
--    FLASH_SALE, BUY_X_GET_Y, TIERED
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO rule_campaign
    (id, name, campaign_id, type_of_rule, value,
     max_discount_value, min_order_value, type_of_user,
     start_time, end_time, payload, status)
VALUES
-- Campaign 3 (ENDED): Percentage
(3, 'Giảm 15% cho đơn từ 300k', 3,
    'PERCENTAGE', 15.00, 80000.00, 300000.00, 'ALL',
    NOW() - INTERVAL '45 days', NOW() - INTERVAL '15 days', NULL, 'ACTIVE'),

-- Campaign 4 (Flash Sale): Flash Sale 30%
(4, 'Flash Sale 30% — Chỉ hôm nay!', 4,
    'FLASH_SALE', 30.00, 300000.00, 100000.00, 'ALL',
    NOW() - INTERVAL '5 days', NOW() + INTERVAL '7 days', NULL, 'ACTIVE'),

-- Campaign 5 (UPCOMING): Fixed Amount
(5, 'Giảm 50k đón Xuân mới', 5,
    'FIXED_AMOUNT', 50000.00, 50000.00, 150000.00, 'ALL',
    NOW() + INTERVAL '30 days', NOW() + INTERVAL '45 days', NULL, 'ACTIVE'),

-- Campaign 6 (VIP): Fixed Amount dành riêng khách Vàng
(6, 'Ưu đãi 200k dành riêng Khách Vàng', 6,
    'FIXED_AMOUNT', 200000.00, 200000.00, 1000000.00, 'GOLD',
    NOW() - INTERVAL '10 days', NOW() + INTERVAL '20 days', NULL, 'ACTIVE'),

-- Campaign 7 (Buy X Get Y): Mua 2 Áo thun (id=4) → Tặng 1 Vớ (id=25)
(7, 'Mua 2 Áo Tặng 1 Vớ', 7,
    'BUY_X_GET_Y', 0.00, NULL, 0.00, 'ALL',
    NOW() - INTERVAL '20 days', NOW() + INTERVAL '10 days',
    '{"product_buy": {"id": 4, "quantity": 2}, "product_get": {"id": 25, "quantity": 1}}',
    'ACTIVE'),

-- Campaign 8 (Tiered): 4 bậc giảm giá
(8, 'Tiered — Càng mua nhiều càng lời', 8,
    'TIERED', 0.00, NULL, 200000.00, 'ALL',
    NOW() - INTERVAL '15 days', NOW() + INTERVAL '15 days',
    '{"tiers": [{"min_order_value": 200000, "discount_value": 20000}, {"min_order_value": 500000, "discount_value": 70000}, {"min_order_value": 1000000, "discount_value": 200000}, {"min_order_value": 2000000, "discount_value": 500000}]}',
    'ACTIVE')
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 3. VOUCHERS  (IDs 3-15)
--    Note: expired_at đã bị xóa ở V2 — không insert cột này
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO voucher
    (id, code, type, rule_id, quantity, quantity_remain,
     limit_client, distribution_channel, status)
VALUES
-- Campaign 3 (ENDED): 500 qty, 32 đã dùng
(3,  'THUDN15',    'GENERIC', 3, 500, 468, 1, 'EMAIL',   'DISABLED'),

-- Campaign 4 (Flash Sale): 1000 qty — điểm nhấn kịch bản demo
(4,  'FLASH1111',  'GENERIC', 4, 1000, 985, 1, 'WEBHOOK', 'ACTIVE'),

-- Campaign 5 (UPCOMING): chưa phát hành
(5,  'XUANMOI50',  'GENERIC', 5, 300,  300, 2, 'EMAIL',   'ACTIVE'),

-- Campaign 6 (VIP): 100 qty, 6 đã dùng
(6,  'VIPGOLD200', 'GENERIC', 6, 100,  94,  1, 'EMAIL',   'ACTIVE'),

-- Campaign 7 (BUY_X_GET_Y): 200 qty, 15 đã dùng
(7,  'MUA2TANG1',  'GENERIC', 7, 200,  185, 1, 'WEBHOOK', 'ACTIVE'),

-- Campaign 8 (Tiered): 500 qty, 37 đã dùng
(8,  'TIERED100',  'GENERIC', 8, 500,  463, 2, 'EMAIL',   'ACTIVE'),

-- Unique vouchers cho Flash Sale 11.11 (giao cho user cụ thể)
-- ALLOCATED = đã phân phối cho user, chưa dùng
-- DISABLED  = đã redeem (consumeVoucher sets DISABLED, không phải USED)
(9,  'FLASH-U001', 'UNIQUE',  4, 1, 1, 1, 'EMAIL', 'ALLOCATED'),
(10, 'FLASH-U002', 'UNIQUE',  4, 1, 0, 1, 'EMAIL', 'DISABLED'),
(11, 'FLASH-U003', 'UNIQUE',  4, 1, 1, 1, 'EMAIL', 'ALLOCATED'),
(12, 'FLASH-U004', 'UNIQUE',  4, 1, 1, 1, 'EMAIL', 'ALLOCATED'),
(13, 'FLASH-U005', 'UNIQUE',  4, 1, 1, 1, 'EMAIL', 'ALLOCATED'),

-- Unique vouchers cho VIP campaign
(14, 'VIP-U001',   'UNIQUE',  6, 1, 0, 1, 'EMAIL', 'DISABLED'),
(15, 'VIP-U002',   'UNIQUE',  6, 1, 1, 1, 'EMAIL', 'ALLOCATED')
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 4. USER_VOUCHER  (IDs 3-28)
--    Phân phối voucher đến người dùng (users 2–18 từ V3 + V9)
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO user_voucher (id, user_id, voucher_id, collected_at, status) VALUES
-- THUDN15 — campaign cũ, 4 user đã dùng
(3,  2,  3, NOW() - INTERVAL '40 days', 'USED'),
(4,  3,  3, NOW() - INTERVAL '38 days', 'USED'),
(5,  4,  3, NOW() - INTERVAL '35 days', 'USED'),
(6,  5,  3, NOW() - INTERVAL '33 days', 'USED'),

-- FLASH1111 generic — user mới nhận
(7,  4,  4, NOW() - INTERVAL '4 days',  'UNUSED'),
(8,  5,  4, NOW() - INTERVAL '4 days',  'UNUSED'),
(9,  6,  4, NOW() - INTERVAL '3 days',  'UNUSED'),
(10, 7,  4, NOW() - INTERVAL '3 days',  'UNUSED'),
(11, 8,  4, NOW() - INTERVAL '2 days',  'UNUSED'),

-- FLASH unique vouchers
(12, 4,  9,  NOW() - INTERVAL '4 days', 'UNUSED'),
(13, 5,  10, NOW() - INTERVAL '4 days', 'USED'),
(14, 6,  11, NOW() - INTERVAL '3 days', 'UNUSED'),
(15, 7,  12, NOW() - INTERVAL '3 days', 'UNUSED'),
(16, 8,  13, NOW() - INTERVAL '2 days', 'UNUSED'),

-- VIPGOLD200 — user 2 (GOLD) + unique
(17, 2,  6,  NOW() - INTERVAL '9 days', 'USED'),
(18, 2,  14, NOW() - INTERVAL '8 days', 'USED'),
(19, 3,  15, NOW() - INTERVAL '7 days', 'UNUSED'),

-- TIERED100 — nhiều user nhận
(20, 4,  8,  NOW() - INTERVAL '14 days', 'UNUSED'),
(21, 5,  8,  NOW() - INTERVAL '13 days', 'UNUSED'),
(22, 9,  8,  NOW() - INTERVAL '12 days', 'UNUSED'),
(23, 10, 8,  NOW() - INTERVAL '11 days', 'UNUSED'),

-- MUA2TANG1
(24, 4,  7,  NOW() - INTERVAL '18 days', 'UNUSED'),
(25, 10, 7,  NOW() - INTERVAL '16 days', 'UNUSED'),
(26, 12, 7,  NOW() - INTERVAL '14 days', 'UNUSED'),

-- PROMO20K (voucher 1 từ V3) — thêm user nhận
(27, 7,  1,  NOW() - INTERVAL '22 days', 'USED'),
(28, 9,  1,  NOW() - INTERVAL '19 days', 'USED')
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 5. ORDERS  (IDs 1-40)
--    40 đơn hàng trải đều 30 ngày — final_price = total_price - discount
--    status: SUCCESS | PENDING
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO "order"
    (id, user_id, total_price, final_price, voucher_id,
     status, payment_method, payment_status, created_at)
VALUES
-- ── Tuần 1 (25-30 ngày trước): Campaign cũ THUDN15 ──────────────────
-- Rule 3: PERCENTAGE 15% max 80k, min 300k
(1,  2,  450000.00, 382500.00, 3,  'SUCCESS', 'COD',   'PAID', NOW() - INTERVAL '28 days'),
(2,  3,  700000.00, 620000.00, 3,  'SUCCESS', 'COD',   'PAID', NOW() - INTERVAL '27 days'),
(3,  4,  350000.00, 297500.00, 3,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '26 days'),
(4,  5,  580000.00, 500000.00, 3,  'SUCCESS', 'COD',   'PAID', NOW() - INTERVAL '25 days'),
(5,  6, 1500000.00,1500000.00, NULL,'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '25 days'),

-- ── Tuần 2 (15-24 ngày trước) ───────────────────────────────────────
-- Rule 1: PROMO20K — PERCENTAGE 20% max 100k, min 500k
(6,  7,  400000.00, 400000.00, NULL,'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '22 days'),
(7,  2, 1850000.00,1750000.00, 1,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '21 days'),
(8,  8,  430000.00, 430000.00, NULL,'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '20 days'),
(9,  9,  600000.00, 500000.00, 1,  'SUCCESS', 'COD',   'PAID', NOW() - INTERVAL '19 days'),
-- Rule 8: TIERED (950k → ≥500k → giảm 70k)
(10, 10, 950000.00, 880000.00, 8,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '18 days'),
-- Rule 8: TIERED (1750k → ≥1M → giảm 200k)
(11, 4, 1750000.00,1550000.00, 8,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '17 days'),
-- Rule 7: BUY_X_GET_Y (tặng vớ 100k)
(12, 5,  750000.00, 650000.00, 7,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '16 days'),
(13, 11, 450000.00, 450000.00, NULL,'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '15 days'),
(14, 12,2250000.00,2150000.00, 7,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '15 days'),

-- ── Tuần 3 (7-14 ngày trước) ────────────────────────────────────────
-- Rule 6: VIPGOLD200 — FIXED 200k min 1M
(15, 2, 2150000.00,1950000.00, 6,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '13 days'),
(16, 3,  500000.00, 500000.00, NULL,'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '12 days'),
-- Rule 2: GIAM50K — FIXED 50k min 200k
(17, 4,  550000.00, 500000.00, 2,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '12 days'),
-- Rule 8: TIERED (2050k → ≥2M → giảm 500k)
(18, 6, 2050000.00,1550000.00, 8,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '11 days'),
(19, 7,  450000.00, 450000.00, NULL,'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '10 days'),
-- Rule 7: BUY_X_GET_Y
(20, 8,  700000.00, 600000.00, 7,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '10 days'),
-- Rule 6: VIP
(21, 9, 2300000.00,2100000.00, 6,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '9 days'),
-- Rule 2: GIAM50K
(22, 10, 250000.00, 200000.00, 2,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '8 days'),
-- Rule 8: TIERED (630k → ≥500k → giảm 70k)
(23, 13, 630000.00, 560000.00, 8,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '8 days'),
-- Rule 7: BUY_X_GET_Y
(24, 14,1100000.00,1000000.00, 7,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '7 days'),

-- ── Tuần 4 (2-6 ngày trước): Flash Sale bắt đầu! ────────────────────
-- Rule 4: FLASH_SALE 30% max 300k
(25, 4,  450000.00, 315000.00, 4,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '5 days'),
(26, 5,  700000.00, 490000.00, 4,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '5 days'),
(27, 6,  550000.00, 385000.00, 4,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '4 days'),
(28, 7, 1600000.00,1300000.00, 4,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '4 days'),
(29, 8,  300000.00, 300000.00, NULL,'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '3 days'),
-- Rule 6: VIP
(30, 9, 2200000.00,2000000.00, 6,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '3 days'),
-- Rule 8: TIERED (750k → ≥500k → giảm 70k)
(31, 10, 750000.00, 680000.00, 8,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '3 days'),
-- Rule 4: FLASH_SALE
(32, 15, 850000.00, 595000.00, 4,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '2 days'),
-- Rule 8: TIERED (1200k → ≥1M → giảm 200k)
(33, 16,1200000.00,1000000.00, 8,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '2 days'),
-- Rule 4: FLASH_SALE
(34, 2,  450000.00, 315000.00, 4,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '2 days'),

-- ── 24 giờ gần nhất: đang nóng bỏng ────────────────────────────────
(35, 3,  700000.00, 490000.00, 4,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '20 hours'),
-- Rule 4: FLASH_SALE 1500k → giảm 300k (max)
(36, 4, 1500000.00,1200000.00, 4,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '15 hours'),
(37, 17, 350000.00, 350000.00, NULL,'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '10 hours'),
-- Rule 8: TIERED (850k → ≥500k → giảm 70k)
(38, 18, 850000.00, 780000.00, 8,  'SUCCESS', 'COD',  'PAID', NOW() - INTERVAL '6 hours'),
-- Rule 6: VIP
(39, 5, 2200000.00,2000000.00, 6,  'SUCCESS', 'VNP', 'PAID', NOW() - INTERVAL '3 hours'),
-- PENDING — đang chờ xử lý (kịch bản demo race condition)
(40, 7,  300000.00, 300000.00, 4,  'PENDING', 'COD',  'UNPAID', NOW() - INTERVAL '30 minutes')
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 6. ORDER_ITEMS  (IDs 1-77)
--    1–3 items/order. price = giá tại thời điểm đặt (snapshot)
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO order_item (id, order_id, product_id, quantity, price) VALUES
-- O1 (450k): Quần Jeans
(1,  1,  11, 1, 450000.00),
-- O2 (700k): Quần Jeans + Áo Polo
(2,  2,  11, 1, 450000.00),
(3,  2,   6, 1, 250000.00),
-- O3 (350k): Áo sơ mi
(4,  3,   5, 1, 350000.00),
-- O4 (580k): Quần tây âu + Quần short
(5,  4,  12, 1, 400000.00),
(6,  4,  13, 1, 180000.00),
-- O5 (1500k): Tai nghe
(7,  5,   1, 1, 1500000.00),
-- O6 (400k): Hoodie + Set vớ
(8,  6,  10, 1, 300000.00),
(9,  6,  25, 1, 100000.00),
-- O7 (1850k): Tai nghe + Áo sơ mi
(10, 7,   1, 1, 1500000.00),
(11, 7,   5, 1, 350000.00),
-- O8 (430k): Áo Polo + Quần short
(12, 8,   6, 1, 250000.00),
(13, 8,  13, 1, 180000.00),
-- O9 (600k): Quần Jeans + Áo thun
(14, 9,  11, 1, 450000.00),
(15, 9,   4, 1, 150000.00),
-- O10 (950k): Áo khoác phao + Hoodie
(16, 10, 32, 1, 650000.00),
(17, 10, 10, 1, 300000.00),
-- O11 (1750k): Tai nghe + Áo Polo
(18, 11,  1, 1, 1500000.00),
(19, 11,  6, 1, 250000.00),
-- O12 (750k): Quần Jeans + Áo thun ×2
(20, 12, 11, 1, 450000.00),
(21, 12,  4, 2, 150000.00),
-- O13 (450k): Áo thun ×3
(22, 13,  4, 3, 150000.00),
-- O14 (2250k): Nồi chiên + Quần Jogger
(23, 14,  3, 1, 2000000.00),
(24, 14, 14, 1, 250000.00),
-- O15 (2150k): Tai nghe + Áo khoác phao
(25, 15,  1, 1, 1500000.00),
(26, 15, 32, 1, 650000.00),
-- O16 (500k): Áo sơ mi + Áo thun
(27, 16,  5, 1, 350000.00),
(28, 16,  4, 1, 150000.00),
-- O17 (550k): Hoodie + Set vớ + Áo thun
(29, 17, 10, 1, 300000.00),
(30, 17, 25, 1, 100000.00),
(31, 17,  4, 1, 150000.00),
-- O18 (2050k): Tai nghe + Áo Blazer
(32, 18,  1, 1, 1500000.00),
(33, 18, 31, 1, 550000.00),
-- O19 (450k): Áo sơ mi + Nón
(34, 19,  5, 1, 350000.00),
(35, 19, 17, 1, 100000.00),
-- O20 (700k): Quần Jeans + Áo Polo
(36, 20, 11, 1, 450000.00),
(37, 20,  6, 1, 250000.00),
-- O21 (2300k): Tai nghe + Áo Blazer + Quần Jogger
(38, 21,  1, 1, 1500000.00),
(39, 21, 31, 1, 550000.00),
(40, 21, 14, 1, 250000.00),
-- O22 (250k): Áo thun + Set vớ
(41, 22,  4, 1, 150000.00),
(42, 22, 25, 1, 100000.00),
-- O23 (630k): Quần Jeans + Quần short
(43, 23, 11, 1, 450000.00),
(44, 23, 13, 1, 180000.00),
-- O24 (1100k): Áo khoác phao + Hoodie + Áo thun
(45, 24, 32, 1, 650000.00),
(46, 24, 10, 1, 300000.00),
(47, 24,  4, 1, 150000.00),
-- O25 (450k): Hoodie + Áo thun
(48, 25, 10, 1, 300000.00),
(49, 25,  4, 1, 150000.00),
-- O26 (700k): Quần Jeans + Áo Polo
(50, 26, 11, 1, 450000.00),
(51, 26,  6, 1, 250000.00),
-- O27 (550k): Hoodie + Set vớ + Áo thun
(52, 27, 10, 1, 300000.00),
(53, 27, 25, 1, 100000.00),
(54, 27,  4, 1, 150000.00),
-- O28 (1600k): Tai nghe + Nón
(55, 28,  1, 1, 1500000.00),
(56, 28, 17, 1, 100000.00),
-- O29 (300k): Hoodie
(57, 29, 10, 1, 300000.00),
-- O30 (2200k): Tai nghe + Áo Blazer + Áo thun
(58, 30,  1, 1, 1500000.00),
(59, 30, 31, 1, 550000.00),
(60, 30,  4, 1, 150000.00),
-- O31 (750k): Áo khoác phao + Nón
(61, 31, 32, 1, 650000.00),
(62, 31, 17, 1, 100000.00),
-- O32 (850k): Hoodie + Áo Blazer
(63, 32, 10, 1, 300000.00),
(64, 32, 31, 1, 550000.00),
-- O33 (1200k): Áo khoác phao + Áo Blazer
(65, 33, 32, 1, 650000.00),
(66, 33, 31, 1, 550000.00),
-- O34 (450k): Áo thun ×3
(67, 34,  4, 3, 150000.00),
-- O35 (700k): Quần Jeans + Áo Polo
(68, 35, 11, 1, 450000.00),
(69, 35,  6, 1, 250000.00),
-- O36 (1500k): Tai nghe
(70, 36,  1, 1, 1500000.00),
-- O37 (350k): Áo sơ mi
(71, 37,  5, 1, 350000.00),
-- O38 (850k): Hoodie + Áo Blazer
(72, 38, 10, 1, 300000.00),
(73, 38, 31, 1, 550000.00),
-- O39 (2200k): Tai nghe + Áo Blazer + Áo thun
(74, 39,  1, 1, 1500000.00),
(75, 39, 31, 1, 550000.00),
(76, 39,  4, 1, 150000.00),
-- O40 (300k): Hoodie — đang PENDING
(77, 40, 10, 1, 300000.00)
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 7. VOUCHER_REDEMPTION  (IDs 1-31)
--    Ghi lại mỗi lần redeem thành công qua checkout
--    Note: không có cột created_at trong bảng này
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO voucher_redemption
    (id, user_id, order_id, voucher_id, ip_address, device_fingerprint, status_of_order)
VALUES
-- Orders 1-4: THUDN15 (voucher 3)
(1,  2,  1,  3, '192.168.1.10',  'fp-user2-chrome-macOS',    'SUCCESS'),
(2,  3,  2,  3, '192.168.1.15',  'fp-user3-chrome-windows',  'SUCCESS'),
(3,  4,  3,  3, '10.0.0.4',      'fp-user4-safari-iPhone',   'SUCCESS'),
(4,  5,  4,  3, '203.113.4.100', 'fp-user5-chrome-android',  'SUCCESS'),

-- Orders 7, 9: PROMO20K (voucher 1)
(5,  2,  7,  1, '192.168.1.10',  'fp-user2-chrome-macOS',    'SUCCESS'),
(6,  9,  9,  1, '42.112.9.20',   'fp-user9-firefox-windows', 'SUCCESS'),

-- Orders 10, 11: TIERED100 (voucher 8)
(7,  10, 10, 8, '171.244.5.30',  'fp-user10-chrome-linux',   'SUCCESS'),
(8,  4,  11, 8, '10.0.0.4',      'fp-user4-safari-iPhone',   'SUCCESS'),

-- Orders 12, 14, 20, 24: MUA2TANG1 (voucher 7)
(9,  5,  12, 7, '203.113.4.100', 'fp-user5-chrome-android',  'SUCCESS'),
(10, 12, 14, 7, '14.248.112.50', 'fp-user12-chrome-windows', 'SUCCESS'),
(11, 8,  20, 7, '1.53.254.10',   'fp-user8-safari-iPad',     'SUCCESS'),
(12, 14, 24, 7, '27.75.100.60',  'fp-user14-chrome-android', 'SUCCESS'),

-- Orders 15, 21, 30, 39: VIPGOLD200 (voucher 6)
(13, 2,  15, 6, '192.168.1.10',  'fp-user2-chrome-macOS',    'SUCCESS'),
(14, 9,  21, 6, '42.112.9.20',   'fp-user9-firefox-windows', 'SUCCESS'),
(15, 9,  30, 6, '42.112.9.20',   'fp-user9-firefox-windows', 'SUCCESS'),
(16, 5,  39, 6, '203.113.4.100', 'fp-user5-chrome-android',  'SUCCESS'),

-- Orders 17, 22: GIAM50K (voucher 2)
(17, 4,  17, 2, '10.0.0.4',      'fp-user4-safari-iPhone',   'SUCCESS'),
(18, 10, 22, 2, '171.244.5.30',  'fp-user10-chrome-linux',   'SUCCESS'),

-- Orders 18, 23, 31, 33, 38: TIERED100 (voucher 8)
(19, 6,  18, 8, '203.113.4.200', 'fp-user6-chrome-windows',  'SUCCESS'),
(20, 13, 23, 8, '103.9.76.40',   'fp-user13-chrome-android', 'SUCCESS'),
(21, 10, 31, 8, '171.244.5.30',  'fp-user10-chrome-linux',   'SUCCESS'),
(22, 16, 33, 8, '203.162.4.90',  'fp-user16-chrome-windows', 'SUCCESS'),
(23, 18, 38, 8, '203.162.4.90',  'fp-user18-safari-macOS',   'SUCCESS'),

-- Orders 25-28, 32, 34-36: FLASH1111 (voucher 4)
(24, 4,  25, 4, '10.0.0.4',      'fp-user4-safari-iPhone',   'SUCCESS'),
(25, 5,  26, 4, '203.113.4.100', 'fp-user5-chrome-android',  'SUCCESS'),
(26, 6,  27, 4, '203.113.4.200', 'fp-user6-chrome-windows',  'SUCCESS'),
(27, 7,  28, 4, '118.69.4.50',   'fp-user7-chrome-linux',    'SUCCESS'),
(28, 15, 32, 4, '125.212.202.70','fp-user15-chrome-android', 'SUCCESS'),
(29, 2,  34, 4, '192.168.1.10',  'fp-user2-chrome-macOS',    'SUCCESS'),
(30, 3,  35, 4, '192.168.1.15',  'fp-user3-chrome-windows',  'SUCCESS'),
(31, 4,  36, 4, '10.0.0.4',      'fp-user4-safari-iPhone',   'SUCCESS')
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 8. DISTRIBUTION_LOG  (IDs 1-28)
--    Lịch sử phân phối voucher qua Email & Webhook
--    Note: không có cột created_at — chỉ có last_attempt_at
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO distribution_log
    (id, voucher_id, channel, recipient, status, retry_count, last_attempt_at, error_message)
VALUES
-- THUDN15 (voucher 3) — EMAIL campaign đã kết thúc
(1,  3, 'EMAIL', 'nguyenvana@gmail.com',      'SENT', 0, NOW() - INTERVAL '44 days', NULL),
(2,  3, 'EMAIL', 'tranvanb@gmail.com',         'SENT', 0, NOW() - INTERVAL '44 days', NULL),
(3,  3, 'EMAIL', 'test_user4@gmail.com',       'SENT', 0, NOW() - INTERVAL '43 days', NULL),
(4,  3, 'EMAIL', 'test_user5@gmail.com',       'SENT', 0, NOW() - INTERVAL '43 days', NULL),
(5,  3, 'EMAIL', 'test_user6@gmail.com',       'SENT', 0, NOW() - INTERVAL '42 days', NULL),
(6,  3, 'EMAIL', 'invalid.email@nogood',       'FAILED', 2, NOW() - INTERVAL '41 days',
        'Connection refused: MX record not found'),
(7,  3, 'EMAIL', 'bounce_test@nonexist.com',   'DLQ',   3, NOW() - INTERVAL '40 days',
        'Max retry exceeded: SMTP 550 user unknown'),

-- FLASH1111 unique vouchers (IDs 9-13) — EMAIL phân phối
(8,  9,  'EMAIL', 'test_user4@gmail.com',      'SENT', 0, NOW() - INTERVAL '4 days',  NULL),
(9,  10, 'EMAIL', 'test_user5@gmail.com',      'SENT', 0, NOW() - INTERVAL '4 days',  NULL),
(10, 11, 'EMAIL', 'test_user6@gmail.com',      'SENT', 0, NOW() - INTERVAL '3 days',  NULL),
(11, 12, 'EMAIL', 'test_user7@gmail.com',      'SENT', 0, NOW() - INTERVAL '3 days',  NULL),
(12, 13, 'EMAIL', 'test_user8@gmail.com',      'SENT', 0, NOW() - INTERVAL '2 days',  NULL),

-- FLASH1111 generic (voucher 4) — WEBHOOK batch phân phối
(13, 4, 'WEBHOOK', 'https://hooks.example.com/promo/receive', 'SENT', 0, NOW() - INTERVAL '5 days', NULL),
(14, 4, 'WEBHOOK', 'https://hooks.example.com/promo/receive', 'SENT', 0, NOW() - INTERVAL '5 days', NULL),
(15, 4, 'WEBHOOK', 'https://partner-api.shop.vn/voucher-hook', 'SENT', 0, NOW() - INTERVAL '5 days', NULL),
(16, 4, 'WEBHOOK', 'https://partner-api.shop.vn/voucher-hook', 'FAILED', 1, NOW() - INTERVAL '4 days',
        'HTTP 503 Service Unavailable'),
(17, 4, 'WEBHOOK', 'https://partner-api.shop.vn/voucher-hook', 'SENT', 1, NOW() - INTERVAL '4 days', NULL),
(18, 4, 'WEBHOOK', 'https://hooks.mobile.vn/notify',           'PENDING', 0, NOW() - INTERVAL '1 hour', NULL),

-- VIPGOLD200 unique vouchers — EMAIL
(19, 14, 'EMAIL', 'admin@promoguard.com',      'SENT', 0, NOW() - INTERVAL '8 days',  NULL),
(20, 15, 'EMAIL', 'nguyenvana@gmail.com',       'SENT', 0, NOW() - INTERVAL '7 days',  NULL),

-- TIERED100 (voucher 8) — EMAIL hàng loạt
(21, 8, 'EMAIL', 'test_user4@gmail.com',       'SENT', 0, NOW() - INTERVAL '14 days', NULL),
(22, 8, 'EMAIL', 'test_user5@gmail.com',       'SENT', 0, NOW() - INTERVAL '13 days', NULL),
(23, 8, 'EMAIL', 'test_user9@gmail.com',       'SENT', 0, NOW() - INTERVAL '12 days', NULL),
(24, 8, 'EMAIL', 'test_user10@gmail.com',      'SENT', 0, NOW() - INTERVAL '11 days', NULL),
(25, 8, 'EMAIL', 'invalid_addr@@broken',       'FAILED', 2, NOW() - INTERVAL '11 days',
        'Invalid email address format'),

-- MUA2TANG1 (voucher 7) — WEBHOOK
(26, 7, 'WEBHOOK', 'https://hooks.example.com/fashion/deal',   'SENT', 0, NOW() - INTERVAL '19 days', NULL),
(27, 7, 'WEBHOOK', 'https://hooks.example.com/fashion/deal',   'SENT', 0, NOW() - INTERVAL '18 days', NULL),
(28, 7, 'WEBHOOK', 'https://hooks.example.com/fashion/deal',   'FAILED', 3, NOW() - INTERVAL '17 days',
        'Max retry exceeded: HTTP 504 Gateway Timeout')
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 9. FRAUD_LOG  (IDs 1-22)
--    Các hành vi gian lận bị phát hiện — đủ 4 enum value chính
--    + legacy values để test FraudLogTable hiển thị đúng
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO fraud_log (id, user_id, ip_address, device_fingerprint, reason, blocked_at) VALUES
-- RATE_LIMIT: IP gửi >5 request/phút
(1,  20, '203.113.99.1',  NULL,                        'RATE_LIMIT',         NOW() - INTERVAL '25 days'),
(2,  21, '118.69.200.50', NULL,                        'RATE_LIMIT',         NOW() - INTERVAL '23 days'),
(3,  22, '14.161.50.200', NULL,                        'RATE_LIMIT',         NOW() - INTERVAL '20 days'),

-- IP_LIMIT_EXCEEDED: >3 đơn thành công trong 24h cùng IP
(4,  23, '42.112.100.10', 'fp-shared-cafe-PC',         'IP_LIMIT_EXCEEDED',  NOW() - INTERVAL '18 days'),
(5,  24, '42.112.100.10', 'fp-shared-cafe-PC',         'IP_LIMIT_EXCEEDED',  NOW() - INTERVAL '17 days'),
(6,  25, '1.53.100.100',  'fp-office-network-chrome',  'IP_LIMIT_EXCEEDED',  NOW() - INTERVAL '10 days'),

-- USER_REUSED: Cùng user dùng voucher >limitClient lần
(7,  2,  '192.168.1.10',  'fp-user2-chrome-macOS',     'USER_REUSED',        NOW() - INTERVAL '15 days'),
(8,  4,  '10.0.0.4',      'fp-user4-safari-iPhone',    'USER_REUSED',        NOW() - INTERVAL '12 days'),
(9,  5,  '203.113.4.100', 'fp-user5-chrome-android',   'USER_REUSED',        NOW() - INTERVAL '8 days'),

-- DEVICE_REUSED: Cùng device fingerprint dùng voucher > limitClient lần
(10, 30, '171.244.1.100', 'fp-shared-device-android',  'DEVICE_REUSED',      NOW() - INTERVAL '14 days'),
(11, 31, '203.162.1.50',  'fp-shared-device-android',  'DEVICE_REUSED',      NOW() - INTERVAL '14 days'),
(12, 32, '1.53.50.80',    'fp-public-terminal-01',     'DEVICE_REUSED',      NOW() - INTERVAL '7 days'),

-- MULTI_ACCOUNT_DEVICE: >3 user khác nhau cùng 1 device trong 24h
(13, 40, '118.69.5.60',   'fp-suspect-device-XR',      'MULTI_ACCOUNT_DEVICE', NOW() - INTERVAL '9 days'),
(14, 41, '118.69.5.60',   'fp-suspect-device-XR',      'MULTI_ACCOUNT_DEVICE', NOW() - INTERVAL '9 days'),
(15, 42, '118.69.5.60',   'fp-suspect-device-XR',      'MULTI_ACCOUNT_DEVICE', NOW() - INTERVAL '9 days'),
(16, 43, '118.69.5.60',   'fp-suspect-device-XR',      'MULTI_ACCOUNT_DEVICE', NOW() - INTERVAL '9 days'),

-- Legacy values từ dữ liệu cũ (test FraudLogTable hiển thị đúng badge)
(17, 50, '10.10.10.10',   'fp-vpn-client-nordvpn',     'VPN_DETECTED',       NOW() - INTERVAL '30 days'),
(18, 51, '45.142.212.100','fp-vpn-client-expressvpn',  'VPN_DETECTED',       NOW() - INTERVAL '28 days'),
(19, 52, '185.220.101.5', NULL,                        'BOT_DETECTED',       NOW() - INTERVAL '20 days'),
(20, 53, '185.220.101.9', NULL,                        'BOT_DETECTED',       NOW() - INTERVAL '19 days'),
(21, 54, '5.188.62.100',  'fp-multi-acc-tablet',       'MULTI_ACCOUNT',      NOW() - INTERVAL '22 days'),
(22, 55, '194.165.16.50', 'fp-multi-acc-chrome',       'MULTI_ACCOUNT',      NOW() - INTERVAL '21 days')
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 10. NOTIFICATIONS  (IDs 1-5)
--     Thông báo hệ thống cho admin và users
-- ══════════════════════════════════════════════════════════════════════
INSERT INTO notifications (id, type, title, message, reference_id, created_at) VALUES
(1, 'CAMPAIGN_STARTED',
    'Flash Sale 11.11 đã bắt đầu!',
    'Campaign "Flash Sale 11.11 🔥" đã được kích hoạt. 1,000 voucher giảm 30% đang sẵn sàng phân phối.',
    4, NOW() - INTERVAL '5 days'),
(2, 'VOUCHER_DISTRIBUTED',
    'Phân phối voucher FLASH1111 thành công',
    'Đã gửi 15 unique voucher FLASH-U001 → FLASH-U005 qua Email và 500 generic code FLASH1111 qua Webhook.',
    4, NOW() - INTERVAL '4 days'),
(3, 'CAMPAIGN_ENDED',
    'Campaign "Khai Trương Mùa Thu 2025" đã kết thúc',
    'Tổng kết: 32 lượt redeem, tiết kiệm khách hàng 2.1M VND, doanh thu ghi nhận 12.3M VND.',
    3, NOW() - INTERVAL '15 days'),
(4, 'FRAUD_ALERT',
    '⚠️ Phát hiện 16 hành vi gian lận trong 24 giờ qua',
    'Hệ thống đã tự động block: 3 IP_LIMIT_EXCEEDED, 4 MULTI_ACCOUNT_DEVICE, 3 USER_REUSED, 3 RATE_LIMIT và 3 legacy. Xem chi tiết tại Fraud Logs.',
    NULL, NOW() - INTERVAL '9 days'),
(5, 'CAMPAIGN_UPCOMING',
    'Campaign "Chào Xuân Bính Ngọ 2026" sắp bắt đầu',
    'Campaign khởi động sau 30 ngày nữa. Hãy chuẩn bị voucher và danh sách phân phối.',
    5, NOW() - INTERVAL '2 days')
ON CONFLICT (id) DO NOTHING;

-- Gửi thông báo đến admin (user 1) và một số user liên quan
INSERT INTO notification_recipients
    (notification_id, recipient_id, is_read, is_deleted)
VALUES
(1, 1, true,  false),   -- admin đã đọc
(1, 2, true,  false),   -- nguyenvana đã đọc
(2, 1, true,  false),
(2, 2, false, false),
(3, 1, true,  false),
(4, 1, false, false),   -- admin chưa đọc (badge alert)
(5, 1, false, false)
ON CONFLICT ON CONSTRAINT uq_notification_recipient DO NOTHING;

-- ══════════════════════════════════════════════════════════════════════
-- 11. RESET SEQUENCES
-- ══════════════════════════════════════════════════════════════════════
SELECT setval('campaign_id_seq',
    COALESCE((SELECT MAX(id) FROM campaign), 1));
SELECT setval('rule_campaign_id_seq',
    COALESCE((SELECT MAX(id) FROM rule_campaign), 1));
SELECT setval('voucher_id_seq',
    COALESCE((SELECT MAX(id) FROM voucher), 1));
SELECT setval('user_voucher_id_seq',
    COALESCE((SELECT MAX(id) FROM user_voucher), 1));
SELECT setval(pg_get_serial_sequence('"order"', 'id'),
    COALESCE((SELECT MAX(id) FROM "order"), 1));
SELECT setval('order_item_id_seq',
    COALESCE((SELECT MAX(id) FROM order_item), 1));
SELECT setval('voucher_redemption_id_seq',
    COALESCE((SELECT MAX(id) FROM voucher_redemption), 1));
SELECT setval('distribution_log_id_seq',
    COALESCE((SELECT MAX(id) FROM distribution_log), 1));
SELECT setval('fraud_log_id_seq',
    COALESCE((SELECT MAX(id) FROM fraud_log), 1));
SELECT setval('notifications_id_seq',
    COALESCE((SELECT MAX(id) FROM notifications), 1));
SELECT setval('notification_recipients_id_seq',
    COALESCE((SELECT MAX(id) FROM notification_recipients), 1));

COMMIT;
