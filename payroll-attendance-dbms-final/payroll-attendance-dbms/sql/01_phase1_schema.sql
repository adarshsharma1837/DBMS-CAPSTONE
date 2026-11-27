-- ============================================================================
-- PHASE 1: DATA MODELING & RELATIONAL SCHEMA DESIGN (3NF)
-- Mandatory Base Schema — Used Unchanged Across Phases 2 to 5
-- ============================================================================

DROP DATABASE IF EXISTS payroll_attendance_db;
CREATE DATABASE payroll_attendance_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE payroll_attendance_db;

-- 1. Department (3NF: removes transitive dependency emp_id -> dept_id -> dept_name, location)
CREATE TABLE Department (
    dept_id INT AUTO_INCREMENT PRIMARY KEY,
    dept_name VARCHAR(60) NOT NULL UNIQUE,
    location VARCHAR(60) NOT NULL
);

-- 2. Employee (Core entity with RBAC role mapping)
CREATE TABLE Employee (
    emp_id INT AUTO_INCREMENT PRIMARY KEY,
    emp_code VARCHAR(15) NOT NULL UNIQUE,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(15),
    dept_id INT NOT NULL,
    designation VARCHAR(60) NOT NULL,
    system_role ENUM('HR_ADMIN', 'EMPLOYEE') NOT NULL DEFAULT 'EMPLOYEE',
    password_hash VARCHAR(100) NOT NULL DEFAULT 'emp123',
    hire_date DATE NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_emp_dept FOREIGN KEY (dept_id) REFERENCES Department(dept_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 3. Salary_Structure (3NF: separates compensation template from monthly Payroll snapshots)
CREATE TABLE Salary_Structure (
    salary_id INT AUTO_INCREMENT PRIMARY KEY,
    emp_id INT NOT NULL,
    basic_pay DECIMAL(10, 2) NOT NULL,
    hra DECIMAL(10, 2) NOT NULL,
    allowances DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    pf_deduction DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    effective_from DATE NOT NULL,
    CONSTRAINT fk_sal_emp FOREIGN KEY (emp_id) REFERENCES Employee(emp_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT uq_emp_effective UNIQUE (emp_id, effective_from),
    CONSTRAINT chk_basic_positive CHECK (basic_pay > 0),
    CONSTRAINT chk_hra_nonneg CHECK (hra >= 0),
    CONSTRAINT chk_allow_nonneg CHECK (allowances >= 0),
    CONSTRAINT chk_pf_nonneg CHECK (pf_deduction >= 0)
);

-- 4. Attendance (Daily log; max 1 entry per employee per date)
CREATE TABLE Attendance (
    att_id INT AUTO_INCREMENT PRIMARY KEY,
    emp_id INT NOT NULL,
    att_date DATE NOT NULL,
    check_in_time TIME NULL,
    check_out_time TIME NULL,
    late_minutes INT NOT NULL DEFAULT 0,
    status ENUM('PRESENT', 'LATE', 'HALF_DAY', 'ABSENT', 'ON_LEAVE') NOT NULL,
    CONSTRAINT fk_att_emp FOREIGN KEY (emp_id) REFERENCES Employee(emp_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT uq_emp_att_date UNIQUE (emp_id, att_date),
    CONSTRAINT chk_late_nonneg CHECK (late_minutes >= 0)
);

-- 5. Employee_Leave (Named Employee_Leave to avoid SQL reserved keyword LEAVE)
CREATE TABLE Employee_Leave (
    leave_id INT AUTO_INCREMENT PRIMARY KEY,
    emp_id INT NOT NULL,
    leave_type ENUM('CASUAL', 'SICK', 'EARNED', 'UNPAID') NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    reason VARCHAR(255),
    status ENUM('PENDING', 'APPROVED', 'REJECTED') NOT NULL DEFAULT 'PENDING',
    approved_by INT NULL,
    applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_leave_emp FOREIGN KEY (emp_id) REFERENCES Employee(emp_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_leave_approver FOREIGN KEY (approved_by) REFERENCES Employee(emp_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT chk_leave_dates CHECK (end_date >= start_date)
);

-- 6. Payroll (Monthly processed salary slip)
CREATE TABLE Payroll (
    payroll_id INT AUTO_INCREMENT PRIMARY KEY,
    emp_id INT NOT NULL,
    pay_month TINYINT NOT NULL,
    pay_year SMALLINT NOT NULL,
    working_days TINYINT NOT NULL DEFAULT 22,
    present_days DECIMAL(4, 1) NOT NULL,
    unpaid_leave_days DECIMAL(4, 1) NOT NULL DEFAULT 0.0,
    late_days TINYINT NOT NULL DEFAULT 0,
    gross_salary DECIMAL(10, 2) NOT NULL,
    tax_deducted DECIMAL(10, 2) NOT NULL,
    other_deductions DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    net_salary DECIMAL(10, 2) NOT NULL,
    payment_status ENUM('PROCESSED', 'PAID') NOT NULL DEFAULT 'PROCESSED',
    generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_pay_emp FOREIGN KEY (emp_id) REFERENCES Employee(emp_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT uq_emp_pay_period UNIQUE (emp_id, pay_month, pay_year),
    CONSTRAINT chk_pay_month CHECK (pay_month BETWEEN 1 AND 12),
    CONSTRAINT chk_gross_nonneg CHECK (gross_salary >= 0),
    CONSTRAINT chk_tax_nonneg CHECK (tax_deducted >= 0),
    CONSTRAINT chk_net_nonneg CHECK (net_salary >= 0)
);
