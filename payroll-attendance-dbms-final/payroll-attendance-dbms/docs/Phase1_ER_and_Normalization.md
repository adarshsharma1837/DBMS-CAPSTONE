# Phase 1: Data Modeling, ER Diagram & 3NF Normalization

## 1. Entity-Relationship (ER) Model

```mermaid
erDiagram
    DEPARTMENT ||--o{ EMPLOYEE : "employs (1:N)"
    EMPLOYEE ||--o{ SALARY_STRUCTURE : "has compensation (1:N)"
    EMPLOYEE ||--o{ ATTENDANCE : "logs daily (1:N)"
    EMPLOYEE ||--o{ EMPLOYEE_LEAVE : "applies for (1:N)"
    EMPLOYEE ||--o{ EMPLOYEE_LEAVE : "approves (1:N)"
    EMPLOYEE ||--o{ PAYROLL : "receives monthly (1:N)"

    DEPARTMENT {
        int dept_id PK
        varchar dept_name UK
        varchar location
    }
    EMPLOYEE {
        int emp_id PK
        varchar emp_code UK
        varchar full_name
        varchar email UK
        int dept_id FK
        varchar designation
        enum system_role
        date hire_date
        boolean is_active
    }
    SALARY_STRUCTURE {
        int salary_id PK
        int emp_id FK
        decimal basic_pay
        decimal hra
        decimal allowances
        decimal pf_deduction
        date effective_from
    }
    ATTENDANCE {
        int att_id PK
        int emp_id FK
        date att_date
        time check_in_time
        time check_out_time
        int late_minutes
        enum status
    }
    EMPLOYEE_LEAVE {
        int leave_id PK
        int emp_id FK
        enum leave_type
        date start_date
        date end_date
        enum status
        int approved_by FK
    }
    PAYROLL {
        int payroll_id PK
        int emp_id FK
        tinyint pay_month
        smallint pay_year
        decimal present_days
        decimal unpaid_leave_days
        tinyint late_days
        decimal gross_salary
        decimal tax_deducted
        decimal net_salary
    }
```

## 2. Normalization Rigor (1NF -> 3NF)

1. **First Normal Form (1NF):**
   - Every table defines an atomic primary key (`dept_id`, `emp_id`, `salary_id`, `att_id`, `leave_id`, `payroll_id`).
   - All columns contain single, indivisible values (no multi-valued attendance date lists or combined address blobs).
2. **Second Normal Form (2NF):**
   - All tables use single-attribute surrogate primary keys, eliminating partial dependencies.
   - Natural composite candidate keys—`(emp_id, att_date)` in `Attendance`, `(emp_id, effective_from)` in `Salary_Structure`, and `(emp_id, pay_month, pay_year)` in `Payroll`—have zero non-key attributes depending on only a subset of the key.
3. **Third Normal Form (3NF):**
   - **Department Extraction:** `dept_name` and `location` depend on `dept_id`, not directly on `emp_id`. Moving them into `Department` removes the transitive dependency `emp_id -> dept_id -> {dept_name, location}`.
   - **Salary Structure Extraction:** Base pay components (`basic_pay`, `hra`, `allowances`, `pf_deduction`) are isolated in `Salary_Structure` rather than duplicated across monthly `Payroll` rows, while `Payroll` retains only point-in-time calculated monthly aggregates (`gross_salary`, `tax_deducted`, `net_salary`).
