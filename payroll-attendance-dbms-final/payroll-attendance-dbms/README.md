# Payroll & Attendance Management System (DBMS Capstone)

Full-lifecycle relational database and Node.js/Express web application for a mid-sized IT firm, implementing 3NF schema modeling, triggers, stored functions/procedures, composite index optimization, MySQL RBAC, ACID transactions, and a role-based portal.

## Repository Structure

```text
payroll-attendance-dbms/
├── docs/
│   ├── Output_Traces.md
│   ├── Phase1_ER_and_Normalization.md
│   ├── Phase4_Test_Matrix_and_RBAC.md
│   └── Phase5_Architecture_and_Scaling_Report.md
├── screenshots/
│   ├── 01_phase3_explain_before_after.png
│   ├── 02_phase3_reports_output.png
│   ├── 03_phase4_transactions_and_tests.png
│   ├── 04_phase5_hr_admin_dashboard.png
│   └── 05_phase5_employee_portal.png
├── public/
│   └── index.html
├── sql/
│   ├── 01_phase1_schema.sql
│   ├── 02_phase2_procedures_triggers.sql
│   ├── 03_phase2_seed_data.sql
│   ├── 04_phase3_reports_indexes.sql
│   └── 05_phase4_rbac_tests.sql
├── src/
│   ├── config/
│   │   └── db.js
│   ├── middleware/
│   │   └── auth.js
│   └── app.js
├── .env
├── .env.example
├── .gitignore
├── package.json
└── README.md
```

## Quick Start Guide

### 1. Execute SQL Scripts Sequentially in MySQL 8.0+
```bash
mysql -u root -p < sql/01_phase1_schema.sql
mysql -u root -p < sql/02_phase2_procedures_triggers.sql
mysql -u root -p < sql/03_phase2_seed_data.sql
mysql -u root -p < sql/04_phase3_reports_indexes.sql
mysql -u root -p < sql/05_phase4_rbac_tests.sql
```

### 2. Install Dependencies & Launch Node/Express Server
```bash
npm install
npm start
```

### 3. Open the Role-Based Web Portal
Visit `http://localhost:5000` and test both roles:
- **HR / Admin:** `ananya.verma@nexacorp.in` / `admin123`
- **Employee (Read-Only):** `adarsh.sharma@nexacorp.in` / `emp123`
