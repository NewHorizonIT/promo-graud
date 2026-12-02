#!/usr/bin/env python3
"""
PromoGuard – Fraud Detection Test Script
=========================================
Chạy: python scripts/test_fraud.py

Test 4 cơ chế fraud + 1 cơ chế rate limit:
  T1  Rate Limit          – 6 request/60s cùng IP → request thứ 6 bị 429
  T2  User Reused         – 1 user dùng cùng voucher > limitClient lần
  T3  Device Reused       – 1 device dùng cùng voucher > limitClient lần
  T4  Multi-Account       – > 3 user khác nhau cùng device trong 24h
  T5  IP Limit Exceeded   – > 3 đơn hàng cùng IP trong 24h (mọi voucher)

Setup trước khi chạy
---------------------
1. Khởi động BE (./mvnw spring-boot:run) và FE
2. Điền thông tin vào phần CONFIG bên dưới:
   - Tạo 1 user thường qua POST /api/v1/users/register
   - Tạo campaign + rule + voucher (limitClient=1) qua admin UI
   - Lấy voucherId từ admin UI hoặc GET /api/v1/vouchers
   - Lấy productId từ GET /api/v1/products
"""

import sys
import uuid
import json
import time
import requests

# ── CONFIG ────────────────────────────────────────────────────────────────────
# QUAN TRỌNG: Script này chạy trên LOCAL DEV (rate-limit = 5 req/60s)
# KHÔNG dùng Railway prod URL ở đây — prod đã raise rate-limit lên 200 cho demo Redis Lock
BASE_URL    = "http://localhost:8080/api/v1"

# User dùng để test (phải tồn tại trong DB)
USERNAME    = "anhquan"
PASSWORD    = "1234567"

# Cần có ít nhất 1 sản phẩm và 1 voucher đang ACTIVE với limitClient=1
PRODUCT_ID  = 1
VOUCHER_ID  = 1017   # <- Điền voucher ID vào đây, ví dụ: 5

# Để test Multi-Account, cần 4 user khác nhau
# Script sẽ tự đăng ký nếu để AUTO_REGISTER = True
AUTO_REGISTER = False
EXTRA_USERS = [
    {"username": "fraud_test_u1", "email": "ft1@test.com", "password": "Test@1234"},
    {"username": "fraud_test_u2", "email": "ft2@test.com", "password": "Test@1234"},
    {"username": "fraud_test_u3", "email": "ft3@test.com", "password": "Test@1234"},
    {"username": "fraud_test_u4", "email": "ft4@test.com", "password": "Test@1234"},
]
# ──────────────────────────────────────────────────────────────────────────────

PASS = "\033[92m✓\033[0m"
FAIL = "\033[91m✗\033[0m"
INFO = "\033[94m→\033[0m"
WARN = "\033[93m!\033[0m"
SEP  = "─" * 60


def hdr(title):
    print(f"\n{SEP}")
    print(f"  {title}")
    print(SEP)


def show(label, res, expected_status=None):
    ok = (expected_status is None) or (res.status_code == expected_status)
    icon = PASS if ok else FAIL
    try:
        body = res.json()
    except Exception:
        body = res.text
    code_str = body.get("code", "") if isinstance(body, dict) else ""
    msg_str  = body.get("message", "") if isinstance(body, dict) else str(body)[:100]
    print(f"  {icon} [{res.status_code}] {label}")
    if not ok or res.status_code >= 400:
        print(f"      {INFO} code={code_str}  msg={msg_str}")
    return ok


# ── Auth helpers ──────────────────────────────────────────────────────────────

def login(username, password):
    res = requests.post(f"{BASE_URL}/auth/login",
                        json={"username": username, "password": password},
                        timeout=10)
    if res.status_code != 200:
        print(f"  {FAIL} Login thất bại ({username}): {res.status_code} {res.text[:200]}")
        return None
    return res.json()["result"]["token"]


def register(username, email, password):
    res = requests.post(f"{BASE_URL}/users/register",
                        json={"username": username, "email": email,
                              "password": password, "typeId": 1},
                        timeout=10)
    return res.status_code in (200, 201, 409)   # 409 = already exists, fine


# ── Order helper ──────────────────────────────────────────────────────────────

def order(token, voucher_id=None, fingerprint=None, idempotency_key=None):
    headers = {"Authorization": f"Bearer {token}"}
    if fingerprint:
        headers["X-Visitor-Id"] = fingerprint
    if idempotency_key:
        headers["Idempotency-Key"] = idempotency_key
    body = {
        "voucherId": voucher_id,
        "paymentMethod": "COD",
        "items": [{"productId": PRODUCT_ID, "quantity": 1}],
    }
    return requests.post(f"{BASE_URL}/orders", json=body, headers=headers, timeout=10)


# ── T1: Rate Limit ────────────────────────────────────────────────────────────

def test_rate_limit(token):
    hdr("T1 – Rate Limit  (6 req/60s → request 6 bị 429)")
    print(f"  {INFO} Mỗi request gửi nối tiếp nhau không delay\n")

    blocked = 0
    for i in range(1, 7):
        res = order(token)
        if res.status_code == 429:
            blocked += 1
        label = f"Request #{i}"
        exp   = 429 if i == 6 else None
        show(label, res, exp)

    if blocked >= 1:
        print(f"\n  {PASS} Rate Limit hoạt động – {blocked} request bị block")
    else:
        print(f"\n  {WARN} Chưa thấy 429. Có thể window cũ chưa hết – thử lại sau 60s")

    print(f"\n  {INFO} Đợi 61s cho sliding window reset...")
    for i in range(61, 0, -5):
        print(f"      còn {i}s", end="\r", flush=True)
        time.sleep(5)
    print(" " * 20)


# ── T2: User Reused ───────────────────────────────────────────────────────────

def test_user_reused(token):
    hdr("T2 – User Reused  (cùng user dùng voucher > limitClient lần)")
    if not VOUCHER_ID:
        print(f"  {WARN} VOUCHER_ID chưa set – bỏ qua T2")
        return

    # Lần 1 – nên thành công
    res1 = order(token, voucher_id=VOUCHER_ID, idempotency_key=str(uuid.uuid4()))
    show("Lần 1 (expect 200/201)", res1)

    # Lần 2 – nên bị block nếu limitClient=1
    res2 = order(token, voucher_id=VOUCHER_ID, idempotency_key=str(uuid.uuid4()))
    ok = res2.status_code in (400, 403)
    show("Lần 2 (expect 4xx – USER_REUSED)", res2, 400 if ok else None)

    if ok:
        print(f"\n  {PASS} User Reused fraud hoạt động")
    else:
        print(f"\n  {WARN} Lần 2 không bị block – kiểm tra limitClient của voucher")


# ── T3: Device Reused ─────────────────────────────────────────────────────────

def test_device_reused(token):
    hdr("T3 – Device Reused  (cùng device fingerprint > limitClient lần)")
    if not VOUCHER_ID:
        print(f"  {WARN} VOUCHER_ID chưa set – bỏ qua T3")
        return

    fp = "test-device-fp-" + uuid.uuid4().hex[:8]
    print(f"  {INFO} Device fingerprint: {fp}\n")

    res1 = order(token, voucher_id=VOUCHER_ID, fingerprint=fp, idempotency_key=str(uuid.uuid4()))
    show("Lần 1 cùng device (expect 200/201)", res1)

    res2 = order(token, voucher_id=VOUCHER_ID, fingerprint=fp, idempotency_key=str(uuid.uuid4()))
    ok = res2.status_code in (400, 403)
    show("Lần 2 cùng device (expect 4xx – DEVICE_REUSED)", res2, 400 if ok else None)

    if ok:
        print(f"\n  {PASS} Device Reused fraud hoạt động")
    else:
        print(f"\n  {WARN} Lần 2 không bị block – kiểm tra limitClient của voucher")


# ── T4: Multi-Account Device ──────────────────────────────────────────────────

def test_multi_account(admin_token):
    hdr("T4 – Multi-Account  (> 3 user khác nhau cùng device trong 24h)")
    if not VOUCHER_ID:
        print(f"  {WARN} VOUCHER_ID chưa set – bỏ qua T4")
        return

    if AUTO_REGISTER:
        print(f"  {INFO} Đăng ký 4 test users...\n")
        for u in EXTRA_USERS:
            register(u["username"], u["email"], u["password"])

    fp = "shared-device-fp-" + uuid.uuid4().hex[:8]
    print(f"  {INFO} Device fingerprint chung: {fp}\n")

    tokens = []
    for u in EXTRA_USERS:
        t = login(u["username"], u["password"])
        if t:
            tokens.append((u["username"], t))

    if len(tokens) < 4:
        print(f"  {WARN} Chỉ login được {len(tokens)}/4 users. Điền EXTRA_USERS hoặc bật AUTO_REGISTER.")
        return

    # 3 user đầu dùng cùng device – nên ok
    for idx, (uname, tok) in enumerate(tokens[:3], 1):
        res = order(tok, voucher_id=VOUCHER_ID, fingerprint=fp, idempotency_key=str(uuid.uuid4()))
        show(f"User {idx} ({uname}) cùng device (expect 200/201)", res)

    # User thứ 4 – nên bị block MULTI_ACCOUNT_DEVICE
    uname4, tok4 = tokens[3]
    res4 = order(tok4, voucher_id=VOUCHER_ID, fingerprint=fp, idempotency_key=str(uuid.uuid4()))
    ok = res4.status_code in (400, 403)
    show(f"User 4 ({uname4}) cùng device (expect 4xx – MULTI_ACCOUNT_DEVICE)", res4, 400 if ok else None)

    if ok:
        print(f"\n  {PASS} Multi-Account fraud hoạt động")
    else:
        print(f"\n  {WARN} User 4 không bị block – kiểm tra max-users-per-device-24h config")


# ── T5: IP Limit Exceeded ─────────────────────────────────────────────────────

def test_ip_limit(token):
    hdr("T5 – IP Limit Exceeded  (> 3 đơn thành công cùng IP trong 24h)")
    if not VOUCHER_ID:
        print(f"  {WARN} VOUCHER_ID chưa set – bỏ qua T5")
        return

    print(f"  {INFO} Cần 4 đơn thành công từ cùng IP. Nếu IP limit đã đạt → thử server mới.\n")

    for i in range(1, 5):
        res = order(token, voucher_id=VOUCHER_ID, idempotency_key=str(uuid.uuid4()))
        exp = 400 if i == 4 else None
        show(f"Đơn #{i} (expect {'4xx – IP_LIMIT_EXCEEDED' if i==4 else '200/201'})", res, exp)
        if i < 4:
            time.sleep(0.5)

    print(f"\n  {INFO} Lưu ý: IP limit reset sau 24h (theo DB query)")


# ── Verify: Kiểm tra fraud logs ───────────────────────────────────────────────

def test_fraud_logs(admin_token):
    hdr("Verify – GET /fraud-logs (kiểm tra log đã ghi vào DB)")
    res = requests.get(f"{BASE_URL}/fraud-logs",
                       headers={"Authorization": f"Bearer {admin_token}"},
                       timeout=10)
    show("GET /fraud-logs (expect 200)", res, 200)
    if res.status_code == 200:
        body = res.json()
        total = body.get("totalItems", 0)
        items = body.get("data", [])
        print(f"\n  {INFO} Tổng bản ghi: {total}")
        for item in items[:5]:
            print(f"      – [{item.get('reason')}] user={item.get('user_id')} ip={item.get('ip_address')} at={item.get('created_at','')[:19]}")
        if total > 5:
            print(f"      ... và {total - 5} bản ghi khác")

    res_stats = requests.get(f"{BASE_URL}/fraud-logs/stats",
                             headers={"Authorization": f"Bearer {admin_token}"},
                             timeout=10)
    show("GET /fraud-logs/stats (expect 200)", res_stats, 200)
    if res_stats.status_code == 200:
        stats = res_stats.json().get("result", {})
        print(f"\n  {INFO} total_blocked = {stats.get('total_blocked', 0)}")
        by_reason = stats.get("by_reason", {})
        for reason, count in by_reason.items():
            if count > 0:
                print(f"      – {reason}: {count}")


# ── Main ──────────────────────────────────────────────────────────────────────

def main():
    print("=" * 60)
    print("  PromoGuard – Fraud Detection Test")
    print(f"  BASE_URL   : {BASE_URL}")
    print(f"  PRODUCT_ID : {PRODUCT_ID}")
    print(f"  VOUCHER_ID : {VOUCHER_ID or '(chưa set – T2/T3/T4/T5 sẽ bị bỏ qua)'}")
    print("=" * 60)

    # Login
    hdr("Auth – Lấy token")
    token = login(USERNAME, PASSWORD)
    if not token:
        print(f"\n  {FAIL} Không login được. Kiểm tra USERNAME/PASSWORD trong CONFIG.")
        sys.exit(1)
    print(f"  {PASS} Login thành công: {USERNAME}")

    # Chạy các test
    test_rate_limit(token)
    test_user_reused(token)
    test_device_reused(token)
    test_multi_account(token)
    test_ip_limit(token)
    test_fraud_logs(token)

    print(f"\n{'=' * 60}")
    print("  Xong. Mở http://localhost:5173/admin/fraud để xem Fraud Logs UI.")
    print("=" * 60)


if __name__ == "__main__":
    main()
