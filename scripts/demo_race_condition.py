#!/usr/bin/env python3
"""
PromoGuard — Redis Distributed Lock Demo
==========================================
Bắn TOTAL_REQS request đồng thời vào POST /api/v1/orders.
Kỳ vọng: đúng VOUCHER_QTY đơn thành công, kho về 0, không âm.

Setup trước khi chạy
---------------------
1. Tạo voucher GENERIC trong Admin UI (hoặc dùng API):
     type         = GENERIC
     quantity     = 5          ← số đơn muốn chứng minh
     limit_client = 100        ← tắt fraud per-user, để lock là lớp duy nhất
     status       = ACTIVE
   Ghi lại VOUCHER_ID.

2. Phân phối voucher đó cho tài khoản TEST_USER (Admin → Distributions).

3. Điền các biến trong phần CONFIG bên dưới.

4. (Khuyến nghị) Trước khi chạy, tạm thời bump Railway env:
     rate-limit.requests-per-window = 200   ← tránh rate limit che mất lock demo
     fraud.max-redemptions-per-ip-24h = 20  ← tránh IP block sau 3 đơn

   Sau demo reset về 5 / 3.

Chạy
-----
    pip install requests
    python scripts/demo_race_condition.py
"""

import sys
import uuid
import time
import threading
import requests
from concurrent.futures import ThreadPoolExecutor, as_completed
from collections import Counter

# Force UTF-8 so Vietnamese characters render on Windows terminals
if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")
if hasattr(sys.stderr, "reconfigure"):
    sys.stderr.reconfigure(encoding="utf-8")

# ══════════════════════════════════════════════════════════════════════════════
# CONFIG — Điền vào đây trước khi chạy
# ══════════════════════════════════════════════════════════════════════════════
BASE_URL    = "http://localhost:8080/api/v1"   # ĐỔI thành Railway prod URL khi demo thật
# VD: BASE_URL = "https://promo-graud-be-production.up.railway.app/api/v1"
# QUAN TRỌNG: Dùng Railway prod (rate-limit=200) — KHÔNG dùng localhost ở đây

TEST_USER   = "anhquan"       # username tài khoản thường (đã nhận voucher)
TEST_PASS   = "1234567"

VOUCHER_ID  = 1017               # ← QUAN TRỌNG: ID voucher qty=5, limitClient=100
PRODUCT_ID  = 1               # bất kỳ sản phẩm đang ACTIVE

TOTAL_REQS  = 100             # số request bắn đồng thời
WORKERS     = 100             # ThreadPoolExecutor worker count
# ══════════════════════════════════════════════════════════════════════════════

GREEN  = "\033[92m"
RED    = "\033[91m"
YELLOW = "\033[93m"
CYAN   = "\033[96m"
GRAY   = "\033[90m"
BOLD   = "\033[1m"
RESET  = "\033[0m"

PASS_ICO = f"{GREEN}✓{RESET}"
FAIL_ICO = f"{RED}✗{RESET}"
INFO_ICO = f"{CYAN}→{RESET}"
WARN_ICO = f"{YELLOW}!{RESET}"


# ── Helpers ───────────────────────────────────────────────────────────────────

def banner(title: str):
    sep = "═" * 56
    print(f"\n{CYAN}{sep}{RESET}")
    print(f"{CYAN}  {BOLD}{title}{RESET}")
    print(f"{CYAN}{sep}{RESET}\n")


def login(username: str, password: str) -> str:
    res = requests.post(
        f"{BASE_URL}/auth/login",
        json={"username": username, "password": password},
        timeout=10,
    )
    if res.status_code != 200:
        print(f"  {FAIL_ICO} Login thất bại: {res.status_code} — {res.text[:200]}")
        sys.exit(1)
    token = res.json()["result"]["token"]
    print(f"  {PASS_ICO} Login OK: {username}")
    return token


def get_voucher_qty(token: str, voucher_id: int) -> int | str:
    try:
        res = requests.get(
            f"{BASE_URL}/vouchers/{voucher_id}",
            headers={"Authorization": f"Bearer {token}"},
            timeout=5,
        )
        if res.status_code == 200:
            return res.json()["result"]["quantityRemain"]
        return f"[HTTP {res.status_code}]"
    except Exception as e:
        return f"[ERR: {e}]"


def create_order(token: str, voucher_id: int, product_id: int) -> dict:
    """Gửi 1 request tạo đơn hàng. Trả về dict với success, status, reason."""
    idem_key = str(uuid.uuid4())
    headers = {
        "Authorization":   f"Bearer {token}",
        "Content-Type":    "application/json",
        "Idempotency-Key": idem_key,
        "X-Visitor-Id":    "demo-lock-test-device",   # fixed fingerprint, không ảnh hưởng demo
    }
    body = {
        "voucherId":     voucher_id,
        "paymentMethod": "COD",
        "items": [{"productId": product_id, "quantity": 1}],
    }
    try:
        res = requests.post(f"{BASE_URL}/orders", json=body, headers=headers, timeout=15)
        if res.status_code in (200, 201):
            order_id = res.json().get("result", {}).get("id", "?")
            return {"success": True, "status": res.status_code, "order_id": order_id}
        else:
            try:
                payload = res.json()
                reason = payload.get("message") or payload.get("code") or str(res.status_code)
            except Exception:
                reason = str(res.status_code)
            return {"success": False, "status": res.status_code, "reason": reason}
    except Exception as e:
        return {"success": False, "status": 0, "reason": f"REQUEST_ERROR: {e}"}


def normalize_reason(reason: str, status: int) -> str:
    """Nhóm lý do thất bại thành nhãn ngắn gọn để báo cáo."""
    r = reason.upper()
    if status == 429 or "RATE_LIMIT" in r:
        return "429 — Rate Limit (5 req/60s per IP)"
    if "OUT_OF_STOCK" in r or "QUANTITY" in r:
        return "Hết hàng (OUT_OF_STOCK)"
    if "VOUCHER_BUSY" in r or "BUSY" in r:
        return "Lock timeout (VOUCHER_BUSY)"
    if "USER_REUSED" in r:
        return "Fraud: User Reused"
    if "DEVICE_REUSED" in r:
        return "Fraud: Device Reused"
    if "IP_LIMIT" in r or "IP_LIMIT_EXCEEDED" in r:
        return "Fraud: IP Limit Exceeded"
    if "MULTI_ACCOUNT" in r:
        return "Fraud: Multi-Account Device"
    if "INVALID_STATUS" in r:
        return "Voucher sai status (kiểm tra ACTIVE/ALLOCATED)"
    if "ALREADY_USED" in r:
        return "Voucher đã dùng"
    return f"Lỗi khác: {reason[:60]}"


# ── Main ──────────────────────────────────────────────────────────────────────

def main():
    # Guard
    if VOUCHER_ID <= 0:
        print(f"\n{RED}VOUCHER_ID chưa được điền trong CONFIG.{RESET}")
        print("Tạo voucher qty=5 limitClient=100 trong Admin UI rồi điền ID vào script.")
        sys.exit(1)

    banner("PromoGuard — Redis Distributed Lock Demo")
    print(f"  BASE_URL   : {BASE_URL}")
    print(f"  VOUCHER_ID : {VOUCHER_ID}")
    print(f"  PRODUCT_ID : {PRODUCT_ID}")
    print(f"  TOTAL_REQS : {TOTAL_REQS}\n")

    # 1. Login
    print(f"{GRAY}  Đang login...{RESET}")
    token = login(TEST_USER, TEST_PASS)

    # 2. Trạng thái trước
    qty_before = get_voucher_qty(token, VOUCHER_ID)
    print(f"\n  {INFO_ICO} quantity_remain TRƯỚC: {YELLOW}{BOLD}{qty_before}{RESET}")

    if isinstance(qty_before, int) and qty_before <= 0:
        print(f"\n  {WARN_ICO} Voucher đã hết hàng (quantity_remain={qty_before}).")
        print("  Tạo voucher mới hoặc tăng quantity trước khi chạy demo.")
        sys.exit(1)

    # 3. Bắn concurrent
    print(f"\n  {INFO_ICO} Đang bắn {TOTAL_REQS} requests đồng thời...\n")
    counter = {"done": 0}
    lock = threading.Lock()

    def task(_):
        result = create_order(token, VOUCHER_ID, PRODUCT_ID)
        with lock:
            counter["done"] += 1
            done = counter["done"]
            # Progress bar mỗi 10 request
            if done % 10 == 0 or done == TOTAL_REQS:
                pct = int(done / TOTAL_REQS * 30)
                bar = "█" * pct + "░" * (30 - pct)
                print(f"  [{bar}] {done}/{TOTAL_REQS}", end="\r", flush=True)
        return result

    t0 = time.monotonic()
    with ThreadPoolExecutor(max_workers=WORKERS) as ex:
        futures = [ex.submit(task, i) for i in range(TOTAL_REQS)]
        all_results = [f.result() for f in as_completed(futures)]
    elapsed_ms = int((time.monotonic() - t0) * 1000)
    print()  # newline sau progress bar

    # 4. Phân tích
    successes = [r for r in all_results if r["success"]]
    failures  = [r for r in all_results if not r["success"]]
    reason_counts = Counter(
        normalize_reason(r["reason"], r["status"]) for r in failures
    )

    qty_after = get_voucher_qty(token, VOUCHER_ID)

    # 5. Báo cáo
    banner(f"KẾT QUẢ  ({elapsed_ms} ms)")

    suc_clr = GREEN if len(successes) > 0 else GRAY
    fail_clr = RED if len(failures) > 0 else GRAY
    print(f"  {suc_clr}{BOLD}SUCCESS : {len(successes):>4}{RESET}")
    print(f"  {fail_clr}FAIL    : {len(failures):>4}{RESET}")

    if reason_counts:
        print(f"\n  {GRAY}Phân loại lỗi:{RESET}")
        for reason, cnt in reason_counts.most_common():
            clr = YELLOW if "Rate Limit" in reason else GRAY
            print(f"  {clr}  {cnt:>4}x  {reason}{RESET}")

    print(f"\n  {INFO_ICO} quantity_remain TRƯỚC : {YELLOW}{qty_before}{RESET}")

    after_clr = GREEN if qty_after == 0 else RED
    print(f"  {INFO_ICO} quantity_remain SAU   : {after_clr}{BOLD}{qty_after}{RESET}")

    if successes:
        print(f"\n  {GRAY}Đơn thành công:{RESET}")
        for r in successes:
            print(f"  {GREEN}  Order #{r['order_id']}{RESET}")

    # 6. Assertion
    print()
    sep = "─" * 56
    print(f"{CYAN}{sep}{RESET}")

    qty_ok     = isinstance(qty_after, int) and qty_after == 0
    no_oversell = isinstance(qty_after, int) and qty_after >= 0

    if qty_ok and no_oversell:
        print(f"  {PASS_ICO} {GREEN}{BOLD}PASS{RESET}: quantity_remain = 0, không âm.")
        print(f"  {PASS_ICO} Redis Distributed Lock hoạt động đúng.\n")
        if "429 — Rate Limit" in str(reason_counts):
            print(f"  {WARN_ICO} {YELLOW}Lưu ý: Rate Limit (429) đã lọc một phần requests trước lock.{RESET}")
            print(f"     Để demo thuần lock, bump env rate-limit.requests-per-window=200.\n")
    elif not no_oversell:
        print(f"  {FAIL_ICO} {RED}{BOLD}FAIL{RESET}: quantity_remain = {qty_after} — ÂM! Lock bị broken.")
    else:
        print(f"  {WARN_ICO} {YELLOW}quantity_remain = {qty_after} (> 0).{RESET}")
        print(f"     Có thể không đủ request lọt qua. Kiểm tra rate limit / fraud config.")

    print(f"{CYAN}{sep}{RESET}\n")

    # Hướng dẫn tiếp theo
    if qty_ok:
        print(f"  {INFO_ICO} Mở Admin → Vouchers → Voucher #{VOUCHER_ID} để xác nhận quantity = 0.")
        print(f"  {INFO_ICO} Mở Admin → Orders để thấy đúng {len(successes)} đơn thành công.\n")


if __name__ == "__main__":
    main()
