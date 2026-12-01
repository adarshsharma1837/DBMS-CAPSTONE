# IT Helpdesk & Incident Management Database (DBMS Capstone)

**Submitted By:** Adarsh Sharma (Roll No: `2501010171`)  
**Program:** B.Tech Computer Science & Engineering (Semester 3)  
**Institution:** K.R. Mangalam University, Gurugram  

---

## 1. Problem Statement & Overview
Campus IT departments handle hundreds of hardware, network, software, and portal incidents daily. Manual tracking leads to missed Service Level Agreements (SLAs), unbalanced technician workloads, and zero audit trail. This project implements a normalized **3NF Relational Database (MySQL 8)** paired with an **ACID-compliant REST API (Node.js/Express)** and a **MongoDB Diagnostic Telemetry Extension**.

## 2. Folder Structure
```text
it-helpdesk-dbms-capstone/
├── sql/
│   ├── 01_schema_ddl.sql            # 8 normalized tables, PK/FK, CHECK constraints & indexes
│   ├── 02_triggers_procedures.sql   # SLA triggers, auto-assignment stored procedure & live view
│   ├── 03_seed_data.sql             # Realistic university IT helpdesk seed dataset
│   └── 04_analytical_queries.sql    # CTEs, window functions, SLA reports & FOR UPDATE locking
├── src/
│   ├── db.js                        # MySQL connection pool
│   ├── server.js                    # Express API entry point
│   └── routes/tickets.js            # CRUD, auto-assign & SLA analytics endpoints
├── nosql/
│   └── mongo_diagnostics.js         # MongoDB semi-structured hardware/network telemetry logs
├── docs/
│   ├── er_diagram.png               # Entity-Relationship Diagram
│   └── relational_schema.png        # 3NF Relational Schema with PK/FK links
├── screenshots/
│   └── query_execution_output.png   # Verified execution output of SLA & Workload queries
├── .env.example
├── .gitignore
├── package.json
└── README.md
```

## 3. Execution Commands
```bash
# 1. Load MySQL Schema, Triggers, Seed Data & Analytics
mysql -u root -p < sql/01_schema_ddl.sql
mysql -u root -p < sql/02_triggers_procedures.sql
mysql -u root -p < sql/03_seed_data.sql
mysql -u root -p < sql/04_analytical_queries.sql

# 2. Run Node.js Backend API
cp .env.example .env
npm install
npm start

# 3. Run MongoDB Hybrid Telemetry Script
mongosh it_helpdesk_logs nosql/mongo_diagnostics.js
```
