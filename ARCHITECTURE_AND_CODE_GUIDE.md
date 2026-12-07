# Threedigit Accounting PRO — Engineering Architecture & Code Guide

> **Audience:** Senior Engineers, Maintainers, and Technical Leads  
> **Product:** Threedigit Accounting PRO (`v1.0.0`) by Three Digit Software  
> **Stack:** Electron 45 · React 18 · TypeScript 5.5 · Tailwind CSS 4 · `better-sqlite3` · `electron-vite` · Vitest

---

## 1. Executive Overview & Architectural Philosophy

**Threedigit Accounting PRO** is an **offline-first desktop ERP, POS, Inventory, HR, and Double-Entry Accounting** application built for retail, wholesale, pharmacies, mobile/repair shops, restaurants, and multi-branch commercial operations operating in dual-currency (**USD + SYP**) environments.

### Core Engineering Principles
1. **100% Offline-First Determinism:** Every operational write (sales, purchases, repairs, payroll, shifts, journal entries) executes synchronously inside local **SQLite ACID transactions** (`better-sqlite3`). Checkout never blocks on network latency or internet outages.
2. **Accounting-First Data Model (Never "Fake Math"):** Every financial event posts a balanced **Double-Entry General Ledger** entry (`SUM(debit_cents) === SUM(credit_cents)`) into `journal_entries` and `journal_lines`. Reports and financial statements derive from immutable ledger postings rather than fragile ad-hoc sums.
3. **Integer-Cent Precision:** Monetary calculations convert USD amounts to integer cents (`toCents` / `fromCents`) and use proportional cent allocation (`allocateProportionallyCents`) to eliminate IEEE-754 floating-point penny drift.
4. **Strict Process Isolation:** The React UI (Renderer) has **zero direct access** to Node.js, SQLite, or the filesystem. All privileged operations cross a typed `contextBridge` boundary (`src/preload`) into 124 explicit `ipcMain.handle` endpoints (`src/main/ipc/ipcHandlers.ts`).
5. **Single Codebase, Multi-Industry Adaptation:** One core engine adapts to Retail, Supermarket, Mobile Shop, Pharmacy, Wholesale, Restaurant/Cafe, Barber, and Workshop modes via centralized feature flags in `src/shared/features.ts`.

---

## 2. High-Level System Architecture

```mermaid
flowchart TB
    subgraph Renderer["Renderer Process (React 18 + TypeScript + Tailwind 4)"]
        UI["13 Screens (POS, Inventory, Maintenance, Reports, HQ...)"]
        Ctx["AppContext (Auth, Settings, Business Mode, FX Rate, i18n)"]
        Shared["src/shared (features.ts, analyticsMath.ts)"]
        UI --> Ctx
        UI --> Shared
    end

    subgraph Preload["Preload Bridge (Context Isolation Enabled)"]
        API["window.api (Typed IPC Invokers)"]
    end

    subgraph Main["Electron Main Process (Node.js)"]
        IPC["ipcHandlers.ts (124 IPC Channels)"]
        subgraph Repos["Domain Repositories"]
            POSRepo["posAndAccountingRepo.ts"]
            InvRepo["inventoryAndMaintenanceRepo.ts"]
            EmpRepo["employeesRepo.ts"]
            AuthRepo["authAndSettingsRepo.ts"]
            AnaRepo["analyticsRepo.ts"]
        end
        subgraph Core["Core Engines & Services"]
            GL["postingEngine.ts (GL + 5-Point Reconciler)"]
            DB["db.ts + schema.ts (better-sqlite3)"]
            Lic["licenseService.ts (HW UUID + HMAC)"]
            Bkp["backupService.ts (AES-256-GCM)"]
            Sync["branchSyncService.ts (EOD + HQ Sync)"]
            Prt["printService.ts (ESC/POS + A4 QR)"]
            Err["errorLogger.ts"]
        end
    end

    subgraph Storage["Local & Optional Cloud Storage"]
        SQLite[("accounting.db (SQLite)")]
        Files["license.dat · sys_sync.dat · .db.enc Backups"]
        Cloud["Owner Cloud Portal (Laravel REST API)"]
    end

    UI --> API
    API -->|ipcRenderer.invoke| IPC
    IPC --> Repos
    IPC --> Core
    Repos --> GL
    Repos --> DB
    GL --> DB
    DB --> SQLite
    Lic --> Files
    Bkp --> Files
    Sync -.->|Optional EOD HTTPS Sync| Cloud
```

---

## 3. Repository & Module Map

```text
src/
├── main/                           # Electron Main Process (Node.js)
│   ├── index.ts                    # App lifecycle, BrowserWindow creation, global error hooks
│   ├── database/
│   │   ├── db.ts                   # SQLite connection, runTransaction, query helpers, cent math
│   │   ├── schema.ts               # 28-table DDL, idempotent migrations, default CoA & admin seed
│   │   ├── postingEngine.ts        # Double-entry GL posting, period locks, stock movements, 5-pt reconciler
│   │   ├── licenseService.ts       # Hardware UUID Machine ID, HMAC-SHA256 activation, clock-tamper guard
│   │   └── backupService.ts        # Local USB backup, AES-256-GCM encryption, cloud folder sync & restore
│   ├── repositories/
│   │   ├── posAndAccountingRepo.ts # POS checkout, mixed tender, returns, shifts, Z-report, P&L, cashboxes
│   │   ├── inventoryAndMaintenanceRepo.ts # Products, batches, units, purchases, landed cost, work orders, parties
│   │   ├── employeesRepo.ts        # Employees, attendance, advances (1230), payroll runs (6100)
│   │   ├── analyticsRepo.ts        # Executive financial ratios, YoY/MoM deltas, ABC Pareto, HR analytics
│   │   └── authAndSettingsRepo.ts  # Auth (bcryptjs), RBAC, store settings, FX rate, audit logs
│   ├── services/
│   │   ├── branchSyncService.ts    # Branch pairing, EOD sync batches, offline catch-up, HQ catalog publishing
│   │   ├── printService.ts         # Thermal 80mm/58mm ESC/POS, network printers, cash drawer kick, A4 print
│   │   └── errorLogger.ts          # Structured crash/error file logging & remote telemetry reporting
│   └── ipc/
│       └── ipcHandlers.ts          # 124 IPC handlers bridging Preload -> Repositories & Services
├── preload/
│   ├── index.ts                    # Exposes window.api via contextBridge
│   └── index.d.ts                  # TypeScript contract for window.api
├── shared/                         # Pure TypeScript shared by Main & Renderer (zero Node/DOM deps)
│   ├── features.ts                 # Business-mode presets & mode-specific labels (8 industries)
│   └── analyticsMath.ts            # Pure math: liquidity, profitability, CCC, break-even, ABC Pareto
└── renderer/src/                   # React 18 SPA
    ├── App.tsx                     # Root routing (Activation -> Setup Wizard -> Login -> Main Shell)
    ├── i18n.ts                     # i18next config (AR RTL / EN LTR)
    ├── locales/{ar,en}.json        # Complete UI translation dictionaries
    ├── context/AppContext.tsx      # Global auth user, settings, active features, currency & language state
    ├── components/                 # Layout, Modal, Button, DecimalInput, ToastContext, Financial/HR Analytics tabs
    └── pages/                      # 13 domain screens (Pos, Inventory, Invoices, Debts, Maintenance, etc.)
```

---

## 4. Database Schema Architecture (28 Tables)

Defined and migrated idempotently in `src/main/database/schema.ts`. Every money column uses **USD as the functional accounting currency** (`*_usd`), paired with `exchange_rate_snapshot` and `currency` (`USD` | `SYP`) so historical reports remain exact even when the SYP exchange rate fluctuates.

| Domain | Tables | Responsibility |
| :--- | :--- | :--- |
| **System & Auth** | `settings`, `users`, `audit_logs` | Store profile, active `business_mode`, `current_exchange_rate`, `costing_method` (WAC/FIFO/LAST), RBAC user credentials (`bcryptjs`), and immutable audit trail. |
| **Catalog & Stock** | `categories`, `products`, `product_units`, `product_variants`, `product_batches`, `product_recipes`, `stock_movements` | Stock/Service/Composite/Bundle products, multi-unit conversions (piece/box/carton), color/size/IMEI variants, expiry batches, BOM recipes, and full stock ledger (`stock_movements`). |
| **Sales & Purchasing** | `invoices`, `invoice_items`, `parties`, `installments` | `SALE`, `PURCHASE`, `SALE_RETURN`, `PURCHASE_RETURN` documents, line-item cost/price snapshots, customer/supplier subledgers (`parties`), and installment schedules. |
| **Work Orders / Repairs** | `work_orders`, `work_order_items` | Mobile repairs, workshop jobs, restaurant tables/delivery, and salon bookings. Linked to `invoices.work_order_id` upon completion. |
| **Treasury & Shifts** | `cash_transactions`, `expenses`, `shifts` | Dual-currency cash movements (`IN`/`OUT`), categorized operating expenses, and cashier shift open/close with counted vs. expected variance tracking. |
| **HR & Payroll** | `employees`, `employee_attendance`, `employee_transactions` | Staff profiles, daily attendance/overtime/leave, salary advances, deductions, and payroll disbursements. |
| **General Ledger** | `accounts`, `journal_entries`, `journal_lines`, `accounting_periods` | Standard Chart of Accounts (`1000–6400`), immutable balanced journal headers & integer-cent lines, and period locking (`accounting_periods`). |
| **Multi-Branch & HQ** | `branch_sync_log`, `hq_cache` | Tracks synced EOD dates for automatic multi-day offline catch-up and caches HQ branch summaries locally. |

---

## 5. The Double-Entry Accounting Engine (`postingEngine.ts`)

### 5.1 Chart of Accounts (`1000–6400`)

| Range | Code | Account (EN) | Normal Side | Usage |
| :--- | :--- | :--- | :--- | :--- |
| **Assets (`1000`)** | `1110` | Cash Drawer - USD | Debit | USD cash sales, receipts, deposits, withdrawals |
| | `1111` | Cash Drawer - SYP | Debit | SYP cash drawer (stored in USD-equivalent cents at snapshot rate) |
| | `1120` | Bank & Transfers | Debit | Bank/wire settlements |
| | `1210` | Accounts Receivable (AR) | Debit | Unpaid customer invoices & credit sales |
| | `1220` | Installment Receivables | Debit | Customer installment plans |
| | `1230` | Employee Advances | Debit | Staff advances; auto-credited upon payroll deduction |
| | `1310` | Merchandise Inventory | Debit | Valuation of on-hand stock (`WAC`/`FIFO`/`LAST`) |
| | `1320` | Quarantine Inventory | Debit | Damaged returns under inspection |
| **Liabilities (`2000`)** | `2110` | Accounts Payable (AP) | Credit | Unpaid supplier purchase invoices |
| | `2120` | Customer Advances / Deposits | Credit | Customer credit balances & repair/work-order deposits |
| | `2130` | Accrued Expenses & Payroll | Credit | Accrued liabilities |
| | `2140` | Output Tax Payable | Credit | Collected sales tax |
| **Equity (`3000`)** | `3100` | Capital & Opening Balance | Credit | Initial stock/cash opening balances |
| | `3200` | Retained Earnings | Credit | Accumulated net profit |
| **Revenue (`4000`)** | `4100` | Sales Revenue | Credit | POS product sales |
| | `4110` | Service & Repair Revenue | Credit | Service items & completed work orders/repairs |
| | `4120` | Sales Returns & Discounts | Debit | Contra-revenue for returns and discounts |
| | `4200` | FX Gain / Loss | Credit | Cross-currency debt settlement rate differences |
| **COGS (`5000`)** | `5100` | Cost of Goods Sold | Debit | Cost of sold products & repair spare parts |
| | `5110` | COGS Negative Stock Variance | Debit | Auto-settled cost variance when stock was sold negative and later restocked |
| **Expenses (`6000`)** | `6100` | Salaries & Commissions | Debit | Payroll disbursements |
| | `6200` | Cash Shortage / Overage | Debit | Cashier shift closing variance |
| | `6300` | Inventory Waste & Shrinkage | Debit | Damaged/lost stocktake adjustments |
| | `6400` | General & Admin Expenses | Debit | Rent, utilities, operational expenses |

### 5.2 Hard Accounting Invariants
1. **Strict Balance Enforcement:** `postJournalEntry()` converts every line to integer cents and throws if `totalDebitCents !== totalCreditCents`. An unbalanced entry can **never** commit.
2. **Period Lock Guard:** Before posting, `postingEngine.ts` checks `accounting_periods`. If the posting date falls inside a locked/closed period, the transaction is rejected.
3. **5-Point Auto-Reconciliation (`reconcileAccounting`):** Continuously cross-checks subledgers against the General Ledger:
   1. **Trial Balance:** `SUM(debit_cents) === SUM(credit_cents)` across all `journal_lines`.
   2. **Cash USD Subledger vs. GL `1110`**
   3. **Customer AR Subledger (`parties`) vs. GL `1210`**
   4. **Supplier AP Subledger (`parties`) vs. GL `2110`**
   5. **Inventory Valuation (`SUM(stock_qty * cost_price_usd)`) vs. GL `1310`**

---

## 6. End-to-End Core Domain Workflows

### 6.1 POS Checkout & Mixed Dual-Currency Tender (`posAndAccountingRepo.ts`)
1. **Idempotency:** Checks `invoices.idempotency_key` to prevent duplicate sales on accidental double-clicks.
2. **Stock & Costing:** Deducts base-unit stock (handling multi-unit multipliers, FIFO batches, and composite recipes), records `stock_movements`, and snapshots `unit_cost_usd_snapshot`.
3. **Mixed Tender Split:** Handles simultaneous USD + SYP payments in one receipt, computes exact change without penny drift, auto-applies any customer advance (`2120`), and records remaining unpaid balance to `parties.balance_usd` (`1210`).
4. **GL Posting:** Debits `1110` (USD), `1111` (SYP), `2120` (applied advance), `1210` (credit due), `4120` (discounts), `5100` (COGS); Credits `4100` (product revenue), `4110` (service revenue), `2140` (tax), `1310` (inventory).

### 6.2 Purchasing, Landed Costs & Negative Stock Settlement (`inventoryAndMaintenanceRepo.ts`)
1. **Landed Cost Allocation:** Freight/shipping (`landed_cost_usd`) is allocated proportionally across purchased items in integer cents (`allocateProportionallyCents`).
2. **Bonus Units:** Free bonus units increase total received quantity while keeping purchase cost constant, accurately lowering effective landed unit cost.
3. **Valuation Update:** Updates `cost_price_usd` via the configured method (`WAC`, `FIFO`, or `LAST`).
4. **Negative Stock Variance (`5110`):** If an item was previously sold while `stock_qty < 0` at an estimated cost, `settleNegativeStockOnPurchase()` computes the exact difference against actual purchase cost and posts the variance between `5110` and `1310`.

### 6.3 Mobile Repair & Work Order Lifecycle (`inventoryAndMaintenanceRepo.ts` + `MaintenanceScreen.tsx`)
1. **Creation (`createWorkOrder`):** Creates `work_orders` row (`OPEN`). In Mobile Shop / Workshop modes, the initial amount represents **Working Cost / Labor ($)**. If a deposit is collected, logs `cash_transactions` (`DEPOSIT`) and posts `Dr 1110/1111` / `Cr 2120`.
2. **Attaching Spare Parts (`attachItemToWorkOrder`):** Deducts `products.stock_qty` (or recipe components), logs `stock_movements` (`WORK_ORDER`), inserts into `work_order_items`, and adds `sell_price_usd * qty` to `estimated_total_usd`.
3. **Cancellation (`status === 'CANCELLED'`):** Atomically restores every attached spare part (and composite components) back to `products.stock_qty`, records `SALE_RETURN` stock movements, and locks the order against further status edits.
4. **Completion (`status === 'COMPLETED'`):**
   - Collects remaining balance (`final_total_usd - deposit_usd`) into `cash_transactions`.
   - Registers a linked `COMPLETED` `SALE` invoice (`INV-<order_number>`, `work_order_id = workOrderId`) with `invoice_items` for each spare part (`PRODUCT`) plus the labor/working cost (`SERVICE`), ensuring visibility in **InvoicesScreen** without double-counting in `workOrdersProfitRow`.
   - Posts balanced GL entry: `Dr 1110/1111` (cash collected), `Dr 2120` (applied deposit), `Cr 4110` (service/repair revenue), plus `Dr 5100` / `Cr 1310` for spare-part COGS.

### 6.4 Multi-Branch Pairing, EOD Sync & HQ Mode (`branchSyncService.ts`)
- **Zero-Touch Pairing:** A branch enters a one-time Pairing Code (`BR01-XXXX-XXXX`) from the Owner Portal -> receives branch token + auto-activates its offline license.
- **Offline-Resilient EOD Sync:** On shift close or scheduled EOD, computes daily sales, profit, cash variances, top products, and low-stock snapshots and pushes them to the cloud portal. Tracks synced dates in `branch_sync_log` so multi-day internet outages auto-catch-up when connectivity returns.
- **Headquarters (HQ) Mode:** Main branch can view consolidated branch KPIs (`HeadquartersScreen.tsx`) and publish Master Catalog templates (products & reference prices with `0` stock) to onboard new branches in minutes.

---

## 7. Security, Licensing & Disaster Recovery

| Subsystem | File | Mechanism |
| :--- | :--- | :--- |
| **Hardware Licensing** | `src/main/database/licenseService.ts` | Derives a permanent 12-char Machine ID from immutable OS hardware UUIDs (`IOPlatformUUID` on macOS, `MachineGuid` on Windows, `/etc/machine-id` on Linux) with in-memory caching, persisted fallback (`machine_id.dat`), and legacy-key backwards compatibility. Activation keys are signed with `HMAC-SHA256` (`expiryDate\|signature`). Includes a clock-tamper guard (`sys_sync.dat`). |
| **RBAC & Overrides** | `authAndSettingsRepo.ts`, `PosScreen.tsx` | Roles (`ADMIN`, `ACCOUNTANT`, `CASHIER`, `STAFF`) with granular permission overrides. Sensitive counter actions (discounts, below-cost sales, returns) require manager password verification and write to `audit_logs`. |
| **Encrypted Backups** | `src/main/database/backupService.ts` | 1-click local/USB `.db` backup plus scheduled **AES-256-GCM** encrypted `.db.enc` exports to Google Drive / OneDrive folders, with atomic restore and integrity verification. |
| **Printing** | `src/main/services/printService.ts` | Supports 80mm/58mm thermal ESC/POS (USB & TCP/IP network printers), cash drawer kick pulses, barcode labels (`jsbarcode`), and A4 invoices with embedded QR codes (`qrSvg.tsx`). |

---

## 8. Frontend Architecture (`src/renderer`)

- **Navigation & Lifecycle (`App.tsx`):**
  1. Checks license status -> renders `ActivationScreen` if unactivated.
  2. Checks initial setup flag -> renders `SetupWizardScreen` (business mode, store name, currency, admin user).
  3. Checks active session -> renders `LoginScreen`.
  4. Renders `Layout` + active screen (`Dashboard`, `Pos`, `Inventory`, `Invoices`, `DebtsLedger`, `Maintenance`, `ProfitReports`, `Employees`, `Headquarters`, `Settings`).
- **Business-Mode Adaptation (`src/shared/features.ts`):** Dynamically toggles UI modules and labels (e.g., `MaintenanceScreen` renders an interactive Table/Kitchen/Delivery touch UI in Restaurant mode, Repair Orders with IMEI & Working Cost in Mobile Shop mode, and Appointments in Barber mode).
- **Internationalization (`i18n.ts`):** Seamless Arabic (`RTL`) and English (`LTR`) switching with dual-language product names and localized formatting (`src/renderer/src/utils/format.ts`).

---

## 9. Developer Workflow, Testing & Packaging

```bash
# 1. Install dependencies (rebuilds better-sqlite3 native module for Electron)
npm install

# 2. Run in development mode with HMR
npm run dev

# 3. Strict TypeScript checks (Main + Preload + Renderer)
npm run typecheck

# 4. Run accounting & analytics unit tests (Vitest)
npm test

# 5. Build production desktop installers
npm run build:mac    # Outputs macOS .dmg / .zip in dist/
npm run build:win    # Outputs Windows NSIS .exe in dist/
```

---

## 10. Senior Engineering Playbook (Extending Safely)

When adding features to this codebase, follow these rules to preserve financial integrity:

1. **Always Wrap Multi-Step Writes in `runTransaction(db => ...)`:** Never split stock deduction, invoice creation, and GL posting across separate calls.
2. **Never Bypass `postJournalEntry()`:** Any new feature that touches cash, receivables, payables, inventory value, revenue, or expenses **must** post balanced debit/credit lines and pass `reconcileAccounting()`.
3. **Keep `src/shared` Pure:** Put business math and feature flags in `src/shared/` so they can be unit-tested in Vitest without booting Electron.
4. **Add Schema Changes Idempotently:** In `src/main/database/schema.ts`, check `PRAGMA table_info(...)` before running `ALTER TABLE ... ADD COLUMN` so existing customer `.db` files upgrade cleanly on launch.
5. **Expose New Backend Capabilities in 3 Places:**
   - Implement in `src/main/repositories/*` (or `services/*`)
   - Register channel in `src/main/ipc/ipcHandlers.ts`
   - Expose & type in `src/preload/index.ts` and `src/preload/index.d.ts`
