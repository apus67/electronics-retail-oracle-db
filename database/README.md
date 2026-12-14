# Database Engineering Reference (Oracle SQL & PL/SQL)

This directory contains the modularized Oracle Database scripts for the multi-branch electronics retail, IMEI/Serial inventory, repair/warranty, HR/payroll, and RBAC platform.

---

## Execution Order

Run the scripts sequentially in Oracle SQL*Plus, SQLcl, or Oracle SQL Developer:

| Order | Script | Objects Created | Purpose |
| :---: | :--- | :--- | :--- |
| 1 | [`01_schema_tables.sql`](01_schema_tables.sql) | 33 `TABLE` definitions | Core OLTP schema with identity keys |
| 2 | [`02_constraints_and_rules.sql`](02_constraints_and_rules.sql) | 133 DDL constraints, 1 helper SP, 12 triggers | Declarative PK/FK/CHECK/UNIQUE rules + Compound Triggers |
| 3 | [`03_functions.sql`](03_functions.sql) | 8 `FUNCTION` objects | Reusable pricing, stock, loyalty, and status helpers |
| 4 | [`04_procedures.sql`](04_procedures.sql) | 28 `PROCEDURE` objects | Transactional APIs, payroll calculation, and BI `SYS_REFCURSOR` reports |
| 5 | [`05_triggers.sql`](05_triggers.sql) | 16 `TRIGGER` objects | Inventory sync, line-item math, fraud detection, VIP & warranty automation |
| 6 | [`06_seed_data.sql`](06_seed_data.sql) | Identity resets + sample rows | Initial branches, roles, BCrypt accounts, products, serials, and invoices |

---

## Schema Domains (33 Tables)

| Domain | Tables |
| :--- | :--- |
| **Organization & HR/Payroll** | `CHI_NHANH`, `NHAN_VIEN`, `CA_LAM_VIEC`, `LICH_LAM_VIEC`, `CHAM_CONG` |
| **RBAC & Authentication** | `TAI_KHOAN`, `CHUC_NANG`, `VAI_TRO`, `ROLE_GROUP`, `ROLE_GROUP_ASSIGN_ROLE`, `ACCOUNT_ASSIGN_ROLEGROUP`, `ACCOUNT_ASSIGN_ROLE`, `ACCOUNT_TOKEN` |
| **Catalog & Serial Inventory** | `LOAI_SAN_PHAM`, `SAN_PHAM`, `BIEN_THE_SAN_PHAM`, `NHA_CUNG_CAP`, `PHIEU_NHAP`, `CHI_TIET_PHIEU_NHAP`, `TON_KHO`, `KHO_SERIAL` |
| **Customers & Loyalty/Promos** | `KHACH_HANG`, `LOAI_KHUYEN_MAI`, `KHUYEN_MAI`, `VI_KHUYENMAI` |
| **Retail Sales & Billing** | `HOA_DON`, `CHI_TIET_HOA_DON` |
| **After-Sales, Warranty & Repair** | `DICH_VU`, `PHIEU_DICH_VU`, `CHI_TIET_SU_DUNG_DICH_VU`, `PHIEU_SUA_CHUA`, `CHI_TIET_SU_DUNG_LINH_KIEN`, `BAO_HANH` |

---

## Declarative Integrity Summary (`02_constraints_and_rules.sql`)

- **33 Primary Keys** (`PK_*`), **45 Foreign Keys** (`FK_*`), **10 Unique Constraints** (`UQ_*` covering phone, national ID, username, token, serial numbers, email, and employee shift uniqueness), and **45 Check Constraints** (`CHK_*`).
- Notable business-rule checks:
  - **Exclusive Arc (XOR):** `CHK_LOAI_TAIKHOAN` enforces that every `TAI_KHOAN` row belongs strictly to either an employee (`MA_NV`) or a customer (`MA_KH`).
  - **Temporal & Financial Invariants:** `CHK_CA_GIOBATDAU` (`EXTRACT(HOUR FROM GIO_BAT_DAU) >= 8`), `CHK_CA_GIOLAM`, `CHK_GIO_VAO_RA`, `CHK_KM_DATE`, `CHK_BH_DATE`, `CHK_HD_THANHTIEN_TONG` (`THANH_TIEN <= TONG_TIEN`), `CHK_TK_SOLUONG` (`SO_LUONG_TON >= 0`).
  - **Format Validation:** `REGEXP_LIKE` phone checks (`CHK_KH_SDT_FORMAT`, `CHK_NV_SDT_FORMAT`) and email pattern checks (`CHK_KH_EMAIL_FORMAT`, `CHK_NV_EMAIL_FORMAT`).

---

## Integrity & Compound Triggers (`02_constraints_and_rules.sql`)

To prevent Oracle `ORA-04091` (*table is mutating*) errors when querying or aggregating the triggering table during multi-row DML, six rules are implemented as **Oracle Compound Triggers** (`FOR INSERT OR UPDATE ... COMPOUND TRIGGER`):

| Object | Type | Purpose |
| :--- | :--- | :--- |
| `TRG_LLV_TOIDA_2CA` | Compound Trigger | Limits each employee to at most 2 scheduled shifts per day per branch |
| `TRG_VKM_GIOI_HAN_LUOT` | Compound Trigger | Blocks voucher claims once `KHUYEN_MAI.SO_LUONG_CL <= 0` |
| `TRG_COMP_CTPN_TONG_TIEN` | Compound Trigger | Recomputes `PHIEU_NHAP.TONG_TIEN` across `INSERT/UPDATE/DELETE` on import lines |
| `TRG_COMP_CTHD_CAPNHAT_TONG` | Compound Trigger | Calls `SP_CALC_TONG_TIEN_HD` after changes to `CHI_TIET_HOA_DON` |
| `TRG_COMP_CTDV_CAPNHAT_TONG` | Compound Trigger | Calls `SP_CALC_TONG_TIEN_HD` after changes to `CHI_TIET_SU_DUNG_DICH_VU` |
| `TRG_COMP_CTLK_CAPNHAT_TONG` | Compound Trigger | Calls `SP_CALC_TONG_TIEN_HD` after changes to `CHI_TIET_SU_DUNG_LINH_KIEN` |
| `SP_CALC_TONG_TIEN_HD` | Stored Procedure | Aggregates product + service + spare-part totals and net `THANH_TIEN` on `HOA_DON` |
| `TRG_CTHD_SERIAL_CHINHANH` | Row Trigger | Ensures sold `SERIAL_NUMBER` belongs to the invoicing branch (`MA_CN`) |
| `TRG_HD_KM_TRONG_VI` | Row Trigger | Ensures applied `MA_KM` exists in the customer's `VI_KHUYENMAI` with remaining uses |
| `TRG_CTHD_SOLUONG_TON` | Row Trigger | Guards against overselling beyond branch `TON_KHO.SO_LUONG_TON` |
| `TRG_BH_NGAY_KICH_HOAT` | Row Trigger | Enforces warranty activation date equals invoice date (`HOA_DON.THOI_GIAN_LAP`) |
| `TRG_PN_NV_CHINHANH` | Row Trigger | Verifies the procurement clerk belongs to the receiving branch |
| `TRG_HD_DEL_PROTECT` | Row Trigger | Prevents physical `DELETE` on `HOA_DON` (enforces soft delete via `IS_DELETED = 1`) |

---

## PL/SQL Functions (`03_functions.sql`)

| Function | Return Type | Purpose |
| :--- | :--- | :--- |
| `FN_TINH_TONG_HD(p_ma_hd)` | `NUMBER` | Sums product line totals (`THANH_TIEN`) for an invoice |
| `FN_TINH_TONG_PN(p_ma_pn)` | `NUMBER` | Sums import receipt cost (`SO_LUONG * DON_GIA_NHAP`) |
| `FN_KIEM_TRA_TON_KHO(p_ma_bienthe, p_ma_cn, p_so_luong)` | `NUMBER` | Returns `1` if branch stock is sufficient, else `0` |
| `FN_KIEM_TRA_KM_HOP_LE(p_ma_km)` | `NUMBER` | Validates active status, date window, and remaining voucher quota |
| `FN_TINH_GIAM_GIA(p_ma_km, p_tong_tien)` | `NUMBER` | Computes capped discount (fixed amount or percentage) |
| `FN_TINH_DIEM_TICH_LUY(p_thanh_tien)` | `NUMBER` | Calculates loyalty points (`FLOOR(p_thanh_tien / 1000)`) |
| `FN_LAY_TEN_NHAN_VIEN(p_ma_nv)` | `NVARCHAR2` | Safe employee name lookup with `NO_DATA_FOUND` fallback |
| `FN_KIEM_TRA_TRANG_THAI_BAO_HANH(p_serial_number)` | `NVARCHAR2` | Returns warranty status by serial number |

---

## Stored Procedures (`04_procedures.sql` — 28 Procedures)

- **Auth, HR & Payroll (8):** `INSERT_TAIKHOAN`, `DANG_NHAP_HE_THONG`, `INSERT_NHANVIEN`, `INSERT_CALAMVIEC`, `INSERT_LICHLAMVIEC`, `CHAM_CONG_VAO`, `CHAM_CONG_RA`, `SP_TINH_LUONG_NHAN_VIEN` (computes base salary x role multiplier x attendance ratio + punctuality bonus - late penalty).
- **Master Data & Procurement (7):** `INSERT_KHACHHANG`, `INSERT_NHACUNGCAP`, `INSERT_LOAISANPHAM`, `INSERT_SANPHAM`, `INSERT_BIENTHE_SP`, `INSERT_PHIEUNHAP`, `INSERT_CT_PHIEUNHAP`.
- **POS, Promotions & Settlement (5):** `INSERT_KHUYENMAI`, `TAO_HOADON_MOI`, `INSERT_CT_HOADON`, `AP_DUNG_KHUYENMAI`, `CHOT_THANH_TOAN`.
- **After-Sales & Repair (4):** `INSERT_DICHVU`, `INSERT_PHIEUDICHVU`, `INSERT_CT_SD_DICHVU`, `INSERT_CT_SD_LINHKIEN`.
- **BI & Analytical Lookup Cursors (4):** `THONGKE_DOANHTHU` (daily gross/net revenue cursor), `TOP_SP_BANCHAY` (Top-N best-selling products cursor), `GET_KHACH_HANG_DETAIL`, `TRA_CUU_BAO_HANH_SERIAL`.

---

## Operational & Automation Triggers (`05_triggers.sql` — 16 Triggers)

- **Inventory & Procurement Sync:** `TRG_UPDATE_TONG_MATHANG_LOAI`, `TRG_CAPNHAT_TONKHO_NHAPHANG` (uses `MERGE INTO TON_KHO`), `TRG_TINH_TONG_TIEN_PHIEU_NHAP`, `TRG_CHECK_VA_TRU_KHO_LK`.
- **Sales, Serial & Warranty Lifecycle:** `TRG_CHECK_SERIAL_KHA_DUNG`, `TRG_AUTO_XUAT_SERIAL_BAOHANH` (marks serial sold & creates warranty record), `TRG_CHECK_TRANG_THAI_BAN`, `TRG_CTHD_THANH_TIEN`, `TRG_TINH_TONG_TIEN_HOA_DON`, `TRG_AUTO_HET_HAN_BAOHANH`.
- **Fraud, Attendance & Loyalty Automation:**
  - `TRG_FRAUD_DETECTION`: Uses `PRAGMA AUTONOMOUS_TRANSACTION` to count invoices created per employee in the last hour and blocks creation at `>= 50` invoices/hour.
  - `TRG_CHECK_TRUNG_CA`: Prevents overlapping shift assignments on the same day.
  - `TRG_CHAM_CONG_SIMPLE`: Auto-classifies attendance (`Đi trễ` / `Về sớm` / `Đủ ca`).
  - `TRG_AUTO_TICH_DIEM_VIP`: Credits `KHACH_HANG.DIEM_TICH_LUY` when invoice transitions to `'Đã thanh toán'`.
  - `TRG_KM_TRANG_THAI` & `TRG_CTLK_THANH_TIEN`: Auto-expires promotions and computes repair-part line totals.
