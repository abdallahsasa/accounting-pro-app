# AI Agent Build Prompt & Technical Spec — Threedigit Accounting PRO (Owner Mobile App)

> **How to use this file:** Hand this entire Markdown document directly to your Flutter AI coding agent. It contains the exact live REST API contract, JSON schemas, design tokens (matching the existing Owner Web Portal 1:1), screen specifications, and architecture rules so the agent can build the complete iOS & Android app with zero guesswork.

---

## 1. Mission & Role

Act as a **Senior Flutter Engineer & Fintech UI/UX Designer**. Build a production-ready **iOS & Android Flutter mobile app** named **Threedigit Owner** (`Threedigit Accounting PRO — Owner Portal`) for shop owners to monitor **reports, KPIs, charts, branch performance, inventory/low-stock snapshots, and cashier shift variances** across all their branches.

### Core Constraints
- **Read-Only Executive App:** Reports, statistics, charts, stock monitoring, and shift auditing ONLY. Do **not** include POS selling, branch creation/deletion, or destructive actions.
- **Bilingual RTL-First:** Default **Arabic (RTL)** using **Cairo** font, with a 1-tap toggle to **English (LTR)** using **Plus Jakarta Sans**. All currency and numeric values MUST render in **JetBrains Mono** with `FontFeature.tabularFigures()` and `TextDirection.ltr` isolation so `$` and `-` never invert in RTL.
- **Exact Visual Match:** Mirror the **Institutional Fintech** aesthetic of the existing Owner Web Portal (`owner.css`).

---

## 2. Exact Design System Tokens (1:1 Match with Web Owner Portal)

```dart
class AppColors {
  // Surfaces & Dark Obsidian Chrome
  static const obsidian        = Color(0xFF0B1120); // AppBar / Dark cards / Login hero
  static const obsidianSoft    = Color(0xFF111C33);
  static const canvas          = Color(0xFFF8FAFC); // Main scaffold background
  static const surface         = Color(0xFFFFFFFF); // Cards
  static const subtle          = Color(0xFFF1F5F9); // Filter pills / muted surfaces

  // Borders
  static const borderHairline  = Color(0xFFE2E8F0);
  static const borderStrong    = Color(0xFFCBD5E1);

  // Typography
  static const textPrimary     = Color(0xFF0F172A);
  static const textSecondary   = Color(0xFF475569);
  static const textMuted       = Color(0xFF64748B);
  static const textInverse     = Color(0xFFF8FAFC);

  // Semantic Fintech Accents
  static const blue            = Color(0xFF2563EB);
  static const blueSoft        = Color(0xFFEFF6FF);
  static const emerald         = Color(0xFF059669); // Profit / Positive / Active
  static const emeraldSoft     = Color(0xFFECFDF5);
  static const amber           = Color(0xFFD97706); // Warning / Low Stock / Pending
  static const amberSoft       = Color(0xFFFFFBEB);
  static const rose            = Color(0xFFDC2626); // Loss / Shortage / Revoked
  static const roseSoft        = Color(0xFFFEF2F2);
}
```

- **Border Radii:** `8px` (badges/inputs), `12px` (cards), `16px` (hero/chart panels), `999px` (pills).
- **Card Elevation:** Flat `1px solid #E2E8F0` border + soft shadow `BoxShadow(color: Color(0x0D0F172A), blurRadius: 8, offset: Offset(0, 2))`.
- **Fonts (`google_fonts`):**
  - Arabic UI: `GoogleFonts.cairo()`
  - English UI: `GoogleFonts.plusJakartaSans()`
  - Numbers / Currency / Codes: `GoogleFonts.jetBrainsMono(fontFeatures: [FontFeature.tabularFigures()])`

---

## 3. Live REST API Contract (Already Deployed on Laravel)

- **Default Base URL:** `https://accounting.threedigitsoftware.com` (allow editing on login screen for staging/custom domains, enforce `https://` in release builds).
- **Common Headers on ALL requests:**
  - `Accept: application/json`
  - `Content-Type: application/json`
  - `Accept-Language: ar` or `en` (synced with app language)
- **Authenticated Endpoints Header:**
  - `Authorization: Bearer <owner_token>`
- **Rate Limits:** `/api/v1/owner/login` is throttled at `5 requests/minute`. Handle HTTP `429` gracefully with a friendly localized message. Handle HTTP `401` by clearing the stored token and redirecting to Login.

### 3.1 `POST /api/v1/owner/login`
**Request Body:**
```json
{
  "identifier": "0944112233",
  "password": "secret-password"
}
```
*(Note: `identifier` accepts either owner phone OR email.)*

**Success Response (`200`):**
```json
{
  "ok": true,
  "token": "tdo_...",
  "owner": {
    "id": 1,
    "full_name": "Abdullah Al Sasa",
    "phone": "05441060703",
    "email": "owner@shop.com"
  },
  "organization": {
    "id": 1,
    "name": "X Caffe",
    "max_branches": 3,
    "expiry_date": "LIFETIME",
    "catalog_version": 2
  }
}
```

---

### 3.2 `GET /api/v1/owner/dashboard`
**Query Params:**
- `from`: `YYYY-MM-DD` (default: 30 days ago)
- `to`: `YYYY-MM-DD` (default: today)
- `branch_id`: optional integer (omit for All Branches)

**Success Response (`200`):**
```json
{
  "ok": true,
  "generated_at": "2026-12-06T15:00:00+00:00",
  "filters": { "from": "2026-11-07", "to": "2026-12-06", "branch_id": null },
  "organization": {
    "id": 1,
    "name": "X Caffe",
    "max_branches": 3,
    "used_branches": 3,
    "expiry_date": "LIFETIME",
    "catalog_version": 2,
    "catalog_updated_at": "2026-12-06T14:20:00+00:00"
  },
  "totals": {
    "gross_sales_usd": 14250.0,
    "returns_usd": 180.0,
    "discounts_usd": 220.0,
    "net_sales_usd": 13850.0,
    "cogs_usd": 8400.0,
    "gross_profit_usd": 5450.0,
    "expenses_usd": 1200.0,
    "net_profit_usd": 4250.0,
    "cash_in_usd": 12900.0,
    "cash_out_usd": 3100.0,
    "invoice_count": 312,
    "return_count": 4,
    "receivables_total_usd": 1420.0,
    "payables_total_usd": 650.0,
    "inventory_value_usd": 24800.0
  },
  "low_stock_count": 7,
  "branch_comparison": [
    {
      "id": 1,
      "branch_code": "BR01",
      "name": "Main Branch",
      "is_main": true,
      "status": "ACTIVE",
      "last_synced_at": "2026-12-06T14:55:00+00:00",
      "last_synced_business_date": "2026-12-06",
      "net_sales_usd": 9200.0,
      "gross_profit_usd": 3600.0,
      "expenses_usd": 800.0,
      "net_profit_usd": 2800.0,
      "invoice_count": 210,
      "inventory_value_usd": 16500.0,
      "receivables_total_usd": 980.0,
      "low_stock_count": 4
    }
  ],
  "daily_trend": [
    {
      "business_date": "2026-12-01",
      "net_sales_usd": 520.0,
      "net_profit_usd": 165.0,
      "expenses_usd": 40.0,
      "invoice_count": 14
    }
  ],
  "top_products": [
    {
      "product_key": "uuid-or-name",
      "product_name": "iPhone 13 Pro OLED Screen",
      "category_name": "Screens & Spare Parts",
      "qty_sold": 12,
      "revenue_usd": 1740.0,
      "profit_usd": 600.0
    }
  ],
  "alerts": [
    {
      "id": 10,
      "branch_id": 1,
      "branch_code": "BR01",
      "branch_name": "Main Branch",
      "business_date": "2026-12-06",
      "severity": "WARNING",
      "alert_type": "LOW_STOCK",
      "title": "...",
      "message": "..."
    }
  ],
  "shifts": [ ... ]
}
```

---

### 3.3 `GET /api/v1/owner/branches`
Returns `{ "ok": true, "max_branches": 3, "used_slots": 3, "branches": [...] }`.

### 3.4 `GET /api/v1/owner/inventory`
**Query Params:** `branch_id` (optional), `low_stock_only` (`1` or `0`), `q` (search string for product name/barcode/SKU/category).  
**Response:**
```json
{
  "ok": true,
  "count": 24,
  "items": [
    {
      "id": 1,
      "branch_id": 1,
      "branch_code": "BR01",
      "branch_name": "Main Branch",
      "product_name": "iPhone 13 Pro OLED Screen",
      "barcode": "8802002001",
      "sku": "SCR-IP13P",
      "category_name": "Screens & Spare Parts",
      "stock_qty": 2.0,
      "min_stock_alert": 3.0,
      "cost_price_usd": 95.0,
      "sell_price_usd": 145.0,
      "stock_value_usd": 190.0,
      "is_low_stock": true
    }
  ]
}
```

### 3.5 `GET /api/v1/owner/shifts`
**Query Params:** `branch_id` (optional), `from` (`YYYY-MM-DD`), `to` (`YYYY-MM-DD`).  
**Response:** `{ "ok": true, "shifts": [...] }` — each shift includes `branch`, `business_date`, `cashier_name`, `opened_at`, `closed_at`, `expected_usd`, `counted_usd`, `variance_usd`, `expected_syp`, `counted_syp`, `variance_syp`.

---

## 4. Screens & UX Architecture

### Screen 0 — Obsidian Login
- Dark obsidian header (`#0B1120`) with app logo, title (`Threedigit Accounting PRO`), subtitle (`بوابة المالك · Owner Portal`).
- White elevated card with:
  - Phone / Email input (`identifier`)
  - Password input with show/hide toggle
  - Collapsible "Server URL" advanced field (defaults to `https://accounting.threedigitsoftware.com`)
  - Primary Blue login button (`#2563EB`) with loading spinner
  - AR / EN language switcher pill in top corner

### Shared Shell (Main 4-Tab Bottom Navigation)
- **Obsidian AppBar:** Organization name, active branch pill, Refresh button, and Owner Profile avatar (opens bottom sheet with License Expiry, Language Toggle AR/EN, and Logout).
- **Sticky Global Filter Strip:**
  - Horizontal quick date pills: **اليوم (Today)** · **7 أيام (7D)** · **30 يوم (30D)** · **هذا الشهر (This Month)** · **تاريخ مخصص (Custom Range Picker)**.
  - Branch filter dropdown chip: **جميع الأفرع (All Branches)** or any specific branch.

### Tab 1 — النظرة العامة (`Overview`)
- Pull-to-refresh (`RefreshIndicator`).
- **2×3 Executive KPI Grid:**
  1. **صافي المبيعات (Net Sales)** — `$net_sales_usd` + `invoice_count` invoices
  2. **صافي الربح (Net Profit)** — `$net_profit_usd` + Net Margin `%` badge (emerald if `>= 0`, rose if `< 0`)
  3. **مجمل الربح (Gross Profit)** — `$gross_profit_usd` + Gross Margin `%`
  4. **المصاريف (Expenses)** — `$expenses_usd` (amber/rose)
  5. **المخزون والذمم (Inventory & AR)** — Inventory Value `$inventory_value_usd` + Customer Debts `$receivables_total_usd`
  6. **التدفق النقدي (Cash Flow)** — In `$cash_in_usd` / Out `$cash_out_usd` + Supplier Payables `$payables_total_usd`
- **Interactive Daily Trend Chart (`fl_chart`):** Dual line/area chart (Blue = Net Sales, Emerald = Net Profit) with touch tooltips showing exact date & dollar amounts.
- **Top Products Card:** Top 10 selling products ranked with progress bars, qty sold, revenue, and profit.
- **Recent Alerts Card:** Color-coded alerts (`CRITICAL` rose, `WARNING` amber, `INFO` blue) with branch badge and date.

### Tab 2 — الأفرع (`Branches`)
- **Branch Comparison Bar Chart (`fl_chart`):** Horizontal/vertical bar chart comparing `net_sales_usd` and `net_profit_usd` across branches.
- **Per-Branch Executive Cards:** Branch code badge (`BR01`), name, `HQ / رئيسي` badge if `is_main`, status dot (`ACTIVE` / `PENDING_PAIR` / `REVOKED`), Net Sales, Net Profit, Margin %, Invoice Count, Low Stock badge, and relative `last_synced_at` time.
- Tapping a branch card filters the app to that branch and switches to Overview.

### Tab 3 — المخزون (`Inventory`)
- Search bar (debounced 350ms, queries `?q=...`) + **نواقص فقط (Low Stock Only)** toggle chip.
- Summary bar: total matching SKUs + total inventory cost value.
- Stock list cards: product name, branch badge, category, SKU/barcode, **Current Qty vs. Min Alert** (highlighted in rose/amber when `is_low_stock == true`), Cost / Sell price, and Stock Value.

### Tab 4 — الورديات (`Shifts`)
- Cashier shift audit list filtered by global date range and branch.
- Each card shows branch badge, cashier name, `business_date`, Expected vs. Counted cash (USD & SYP), and a prominent **Variance Pill**:
  - `0.00` → Emerald (`متطابق / Balanced`)
  - `< 0` → Rose (`عجز / Shortage`)
  - `> 0` → Amber (`زيادة / Overage`)

---

## 5. Recommended Packages & Folder Structure

```yaml
dependencies:
  flutter_riverpod: ^2.6.1
  dio: ^5.7.0
  flutter_secure_storage: ^9.2.2
  shared_preferences: ^2.3.3
  fl_chart: ^0.69.2
  google_fonts: ^6.2.1
  intl: ^0.19.0
  lucide_icons: ^0.257.0
```

```text
lib/
├── main.dart
├── core/
│   ├── theme/app_theme.dart          # Exact owner.css colors + Cairo/Jakarta/JetBrains Mono
│   ├── l10n/app_strings.dart         # Full AR & EN dictionaries + locale provider
│   ├── network/api_client.dart       # Dio + Bearer token + Accept-Language + 401/429 handling
│   ├── storage/secure_store.dart     # flutter_secure_storage (token) + cached last dashboard JSON
│   └── utils/formatters.dart         # LTR-isolated USD/SYP & relative date formatters
├── features/
│   ├── auth/                         # LoginScreen, AuthState, AuthRepository
│   ├── dashboard/                    # OverviewTab, KpiGrid, DailyTrendChart, TopProducts, Alerts
│   ├── branches/                     # BranchesTab, BranchComparisonChart, BranchCard
│   ├── inventory/                    # InventoryTab, StockItemCard
│   └── shifts/                       # ShiftsTab, ShiftVarianceCard
└── widgets/
    ├── filter_bar.dart               # Date presets + Branch picker
    ├── metric_card.dart              # Reusable fintech KPI card
    └── status_badge.dart             # Active / Pending / Low Stock / Variance pills
```

---

## 6. Security, Offline UX & Verification Checklist

1. **Token Security:** Store the owner Bearer token ONLY in `flutter_secure_storage` (iOS Keychain / Android Keystore) — never in plain `SharedPreferences`.
2. **Offline Snapshot Cache:** Cache the last successful `/api/v1/owner/dashboard` JSON in encrypted local storage (use a key protected by platform secure storage; reserve `SharedPreferences` for non-sensitive preferences) so the owner still sees their last synced stats if offline, with an amber banner: `عرض آخر نسخة محفوظة (بدون إنترنت) / Showing cached snapshot (offline)`.
3. **No Mutations:** Ensure zero write/delete UI exists outside login/logout.
4. **Before Delivering:**
   - Run `flutter pub get` and `flutter analyze` with **0 errors**.
   - Verify both **Arabic (RTL)** and **English (LTR)** layouts have zero text overflow on 360px phones and tablets.
   - Verify empty states (0 synced days, 0 low-stock items, 0 shifts) and error/retry states render cleanly.


---

## 7. Biometric Authentication & App Lock

Add optional biometric unlocking for the existing authenticated owner session. Preserve the existing Laravel login API and read-only executive scope.

### 7.1 Dependencies & Platform Setup
- Use `local_auth` and `flutter_secure_storage`, selecting versions compatible with the installed Flutter SDK.
- Configure Android biometric permissions and activity requirements, and iOS Face ID usage description and Keychain settings according to the installed package documentation.
- Support Android fingerprint and supported strong biometrics, and iOS Face ID / Touch ID. On unsupported platforms (including web), provide normal password login without pretending biometrics are available.

### 7.2 Authentication Flow & Security
- Require successful phone/email and password login before enabling biometrics. Make enrollment optional in Security Settings.
- Biometrics unlock an existing valid session; they do not replace Laravel authentication or extend server token expiry.
- Never store passwords or biometric templates. Protect the Bearer token using platform-backed secure storage and, where supported, biometric-gated key access. Do not treat a UI-only biometric check as cryptographic protection.
- Block access to protected screens and cached reports until authentication succeeds. Prevent sensitive content from flashing before unlock.
- Default inactivity lock: 5 minutes. Offer immediate lock on backgrounding, 1, 5 and 15 minute settings. Handle lifecycle changes without repeated prompts or bypasses.
- Provide password-based fallback using the existing login endpoint. Handle unavailable hardware, missing enrollment, cancellation, lockout and enrollment changes safely; require normal login again when protection is invalidated.
- Handle HTTP 401 by clearing the session and returning to login. On logout or account/server change, clear tokens, cached financial data and biometric session state.
- Encrypt financial snapshots at rest and isolate them by server, owner, organization and filter context. Never display one owner's cached data to another. Keep the offline snapshot banner and timestamp. Do not claim offline authentication verifies current server authorization.
- Provide fully localized Arabic RTL and English LTR security settings and unlock screens, matching the existing design tokens.

## 8. Professional PDF Report Export

Generate PDF reports locally from verified API responses. No new backend endpoint is required if the existing response contains all necessary data. Preserve read-only behavior.

### 8.1 Dependencies
- Use `pdf`, `printing`, `share_plus` and `path_provider` where supported, with SDK-compatible versions and platform-specific fallbacks.
- Bundle licensed Arabic-compatible and Latin fonts as app assets for offline PDF generation. Verify Arabic shaping, RTL layout and LTR-isolated numeric/currency fields in the actual rendered PDF.

### 8.2 Supported Reports
1. Executive Financial Summary (sales, gross profit, expenses, net profit, cash flow and available balances).
2. Branch Performance Comparison.
3. Inventory and Low Stock Report.
4. Cashier Shift and Cash Variance Report.

Use only fields actually supplied by the existing API. Do not invent transaction-level sales details or present a summary as a complete statutory profit-and-loss statement. Clearly distinguish inventory snapshots from period-based financial totals.

### 8.3 Export Workflow & Design
- Add an Export PDF action to the relevant report tabs, without adding unnecessary bottom navigation tabs.
- Use the selected branch, date range and applicable search/low-stock filters. Do not imply inventory is historical if the endpoint only returns current snapshots.
- Include Threedigit Accounting PRO branding, organization name, report title, branch scope, applicable period, generation timestamp and available data freshness/synchronization timestamps.
- Use A4 layouts, existing institutional fintech colors, KPI summaries, tables and charts where appropriate, repeated table headers and page numbers.
- Preserve USD and SYP values, signs and precision. Use server-provided totals rather than recalculating accounting results from incomplete data.
- Label cached/offline reports clearly with their actual cached filters and timestamp; do not export a mismatched snapshot as a newly requested period. Handle empty data and unavailable timestamps honestly.
- Support PDF preview, saving, printing and native sharing through installed apps such as WhatsApp and email. On web, provide supported download/print alternatives if web is enabled.
- Require an unlocked session before exporting; share only after explicit user action. Use private temporary storage, clean up temporary files safely after use, and warn that exported/shared copies are outside app protection.
- Handle large reports without blocking the UI, and show localized progress and error states.

## 9. Additional Acceptance Criteria & Scope Control

- Test biometric enrollment, success, failure, cancellation, unavailable hardware, fallback, inactivity locking, session expiry, account isolation and logout cleanup.
- Test PDF Arabic shaping and RTL, English LTR, negative amounts, USD/SYP formatting, branch/date filters, empty and offline states, long tables and multipage pagination.
- Run `flutter pub get`, `flutter analyze` and `flutter test`. Verify biometrics on real Android/iOS hardware where available; document untested platforms and limitations. iOS build/signing requires macOS and Xcode.
- Update README.md with setup steps and IMPLEMENTATION_PLAN.md / PROGRESS.md with the implementation and verification status.
- Do not add push notifications, Firebase, FCM, APNs, notification permissions, notification preferences or a new notification center. Preserve the original read-only dashboard Recent Alerts Card only.
- Do not rebuild the desktop accounting system or modify/deploy the Laravel backend without explicit approval. If existing API details are missing, document the gap rather than inventing endpoints or financial data.
- Present the updated implementation plan in Arabic before coding. Implement the base app first, then biometric protection, then PDF export. Communicate with the project owner in Arabic.
