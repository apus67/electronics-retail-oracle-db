# Electronics Retail & After-Sales Database System (Oracle PL/SQL + Java Swing)

An end-to-end **Oracle Database Engineering & Desktop Retail Management System** built on a normalized **33-table OLTP schema** for multi-branch electronics retail, Serial/IMEI-level inventory control, point-of-sale billing, repair & warranty lifecycle management, shift/payroll automation, and role-based access control (RBAC).

> **Engineering Focus (DE / AE / DA):** Designed around strong database-layer guarantees — **133 declarative DDL constraints**, **28 PL/SQL triggers** (including **6 Oracle Compound Triggers** solving `ORA-04091`), **29 stored procedures** (transactional APIs, payroll engine, and `SYS_REFCURSOR` BI reports), **8 PL/SQL functions**, and **4 concurrency control experiments** (Lost Update, Phantom Read, Non-repeatable Read via MVCC/SCN, and Deadlock resolution).

---

## Architecture Overview

```mermaid
flowchart LR
    UI["Java Swing Client<br/>FlatLaf + JFreeChart<br/>(app/src/main/java)"] -->|JDBC ojdbc8| API["Oracle PL/SQL API Layer<br/>29 Stored Procedures<br/>8 Functions"]
    API --> TRG["Rule & Automation Layer<br/>12 Integrity / Compound Triggers<br/>16 Operational Triggers"]
    TRG --> DB[("Oracle OLTP Core<br/>33 Normalized Tables<br/>133 Constraints")]
    DB -->|SYS_REFCURSOR| BI["BI Dashboards & Reports<br/>Revenue, Top-N, Warranty, Payroll"]
```

---

## Key Database Engineering Metrics

| Component | Count | Highlights |
| :--- | :---: | :--- |
| **Normalized Tables** | **33** | Multi-branch sales, Serial/IMEI tracking, repairs, warranty, payroll, RBAC |
| **DDL Constraints** | **133** | 33 PK, 45 FK, 45 CHECK (incl. XOR arc & regex rules), 10 UNIQUE |
| **PL/SQL Triggers** | **28** | 6 **Compound Triggers** (`ORA-04091`-safe), fraud detection, auto-inventory `MERGE` |
| **Stored Procedures** | **29** | Transactional workflows, payroll calculation, `SYS_REFCURSOR` BI reporting |
| **PL/SQL Functions** | **8** | Invoice/import totals, stock checks, discount & VIP loyalty math |
| **Concurrency Studies** | **4** | Lost Update, Phantom Read, Non-repeatable Read (MVCC/SCN), Deadlock |

---

## SQL & PL/SQL Engineering Highlights

Detailed object-by-object documentation is available in [`database/README.md`](database/README.md).

1. **Normalized OLTP Data Modeling (33 Tables across 6 Domains):**
   - Models product-variant hierarchies (`LOAI_SAN_PHAM` → `SAN_PHAM` → `BIEN_THE_SAN_PHAM`), branch-level stock (`TON_KHO`), unit-level serialization (`KHO_SERIAL`), exclusive-arc accounts (`CHK_LOAI_TAIKHOAN` on `TAI_KHOAN`), and granular RBAC (`VAI_TRO` ↔ `ROLE_GROUP`).
2. **Mutating-Table-Safe Compound Triggers (`02_constraints_and_rules.sql`):**
   - Uses `COMPOUND TRIGGER` blocks (`AFTER EACH ROW` buffering + `AFTER STATEMENT` aggregation) on `CHI_TIET_PHIEU_NHAP`, `CHI_TIET_HOA_DON`, `CHI_TIET_SU_DUNG_DICH_VU`, `CHI_TIET_SU_DUNG_LINH_KIEN`, `LICH_LAM_VIEC`, and `VI_KHUYENMAI` to keep header totals and business invariants consistent without triggering `ORA-04091`.
3. **Real-Time Fraud, Inventory & Audit Enforcement (`05_triggers.sql`):**
   - `TRG_FRAUD_DETECTION` employs `PRAGMA AUTONOMOUS_TRANSACTION` to detect anomalous billing bursts (`>= 50` invoices/hour per employee).
   - `TRG_CAPNHAT_TONKHO_NHAPHANG` synchronizes branch stock via Oracle `MERGE INTO`.
   - `TRG_HD_DEL_PROTECT` blocks hard deletes on `HOA_DON`, enforcing soft deletes (`IS_DELETED = 1`).
4. **Analytical & Payroll Stored Procedures (`04_procedures.sql`):**
   - `THONGKE_DOANHTHU` & `TOP_SP_BANCHAY`: Parameterized `SYS_REFCURSOR` aggregations powering executive revenue and top-product dashboards.
   - `SP_TINH_LUONG_NHAN_VIEN`: Computes monthly payroll from base salary, RBAC role multiplier, attendance logs (`CHAM_CONG`), punctuality bonus, and late penalties.
   - `TRA_CUU_BAO_HANH_SERIAL`: End-to-end device lifecycle lookup joining serial inventory, invoice, customer, and warranty status.
5. **Oracle Concurrency Control Analysis (`docs/technical_report.pdf`, Chapter 4):**
   - Practical reproduction and mitigation of **Lost Update** (`SELECT ... FOR UPDATE`), **Phantom Read** (`ISOLATION LEVEL SERIALIZABLE`), **Non-repeatable Read** (MVCC Snapshot Isolation via SCN & Undo Tablespace), and **Deadlock** (`ORA-00060` detection & automatic rollback).

---

## Repository Structure

```text
.
├── README.md
├── .gitignore
├── database/
│   ├── README.md                                  # Full catalog of 33 tables, 28 triggers, 29 SPs & 8 functions
│   ├── 01_schema_tables.sql                       # 33 normalized OLTP tables
│   ├── 02_constraints_and_rules.sql               # 133 DDL constraints + 6 Compound Triggers + SP_CALC_TONG_TIEN_HD
│   ├── 03_functions.sql                           # 8 PL/SQL business helper functions
│   ├── 04_procedures.sql                          # 28 transactional, payroll & BI reporting procedures
│   ├── 05_triggers.sql                            # 16 operational, inventory, loyalty & fraud triggers
│   └── 06_seed_data.sql                           # Clean sample seed data (BCrypt-hashed demo accounts)
├── app/
│   ├── pom.xml                                    # Java 21 Maven build (ojdbc8, FlatLaf, JFreeChart, jBCrypt, JavaMail)
│   └── src/
│       └── main/
│           ├── java/                              # MVC / DAO / View desktop client modules
│           └── resources/
│               └── application.properties.example # Sanitized Oracle JDBC & SMTP configuration template
└── docs/
    └── technical_report.pdf                       # Full technical documentation (ERD, constraints, PL/SQL, concurrency & UI)
```

---

## Quickstart

### 1. Provision the Oracle Database
Execute the scripts in [`database/`](database) in numerical order (`01` through `06`) against Oracle Database (`19c` / `21c` / `23c` recommended):
```sql
@database/01_schema_tables.sql
@database/02_constraints_and_rules.sql
@database/03_functions.sql
@database/04_procedures.sql
@database/05_triggers.sql
@database/06_seed_data.sql
```

### 2. Configure Application Credentials
Copy the template configuration file and enter your local Oracle & SMTP credentials (never commit `application.properties`):
```bash
cp app/src/main/resources/application.properties.example app/src/main/resources/application.properties
```

### 3. Build & Run the Java Client
Requires **Java 21+** and **Maven 3.8+**:
```bash
cd app
mvn clean compile exec:java
```

---

## Documentation & Project Context

- **Full Technical Report:** [`docs/technical_report.pdf`](docs/technical_report.pdf) (covers system requirements, ERD, relational schema, integrity constraints, PL/SQL triggers & procedures, concurrency control experiments, and UI specifications).
- **Project Context & Contributions:** Originally developed as a 4-member database engineering project (`IS210`); curated and packaged here as an engineering portfolio showcase highlighting **Database & System Design, PL/SQL Implementation, Concurrency & Integrity Verification, RBAC Modeling, and Schema Architecture**.
