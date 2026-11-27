-- ============================================================================
-- PHASE 3: QUERY & REPORT DEVELOPMENT + COMPOSITE INDEX OPTIMIZATION
-- ============================================================================

USE payroll_attendance_db;

-- ============================================================================
-- STEP A: Query Execution Plan BEFORE Composite Indexes (Full Table Scan on Attendance)
-- ============================================================================
EXPLAIN
SELECT
    e.emp_code,
    e.full_name,
    d.dept_name,
    COUNT(a.att_id) AS total_late_days,
    SUM(a.late_minutes) AS total_late_minutes,
    ROUND(AVG(a.late_minutes), 1) AS avg_late_minutes
FROM Attendance a
JOIN Employee e ON a.emp_id = e.emp_id
JOIN Department d ON e.dept_id = d.dept_id
WHERE a.status = 'LATE'
  AND a.att_date BETWEEN '2026-08-01' AND '2026-10-31'
GROUP BY e.emp_id, e.emp_code, e.full_name, d.dept_name
ORDER BY total_late_minutes DESC;

-- ============================================================================
-- STEP B: Create Composite Indexes on Filter & Join Columns
-- ============================================================================
CREATE INDEX idx_att_status_date ON Attendance (status, att_date, emp_id);
CREATE INDEX idx_att_emp_date    ON Attendance (emp_id, att_date);
CREATE INDEX idx_payroll_period  ON Payroll (pay_year, pay_month, emp_id);
CREATE INDEX idx_leave_emp_dates ON Employee_Leave (emp_id, status, start_date, end_date);

-- ============================================================================
-- STEP C: Query Execution Plan AFTER Indexing (Index Range Scan using idx_att_status_date)
-- ============================================================================
EXPLAIN
SELECT
    e.emp_code,
    e.full_name,
    d.dept_name,
    COUNT(a.att_id) AS total_late_days,
    SUM(a.late_minutes) AS total_late_minutes,
    ROUND(AVG(a.late_minutes), 1) AS avg_late_minutes
FROM Attendance a
JOIN Employee e ON a.emp_id = e.emp_id
JOIN Department d ON e.dept_id = d.dept_id
WHERE a.status = 'LATE'
  AND a.att_date BETWEEN '2026-08-01' AND '2026-10-31'
GROUP BY e.emp_id, e.emp_code, e.full_name, d.dept_name
ORDER BY total_late_minutes DESC;

-- ============================================================================
-- REPORT 1: Monthly Attendance Summary View
-- ============================================================================
CREATE OR REPLACE VIEW vw_monthly_attendance_summary AS
SELECT
    e.emp_id,
    e.emp_code,
    e.full_name,
    d.dept_name,
    YEAR(a.att_date) AS att_year,
    MONTH(a.att_date) AS att_month,
    SUM(CASE WHEN a.status = 'PRESENT' THEN 1 ELSE 0 END) AS on_time_days,
    SUM(CASE WHEN a.status = 'LATE' THEN 1 ELSE 0 END) AS late_days,
    SUM(CASE WHEN a.status = 'HALF_DAY' THEN 1 ELSE 0 END) AS half_days,
    SUM(CASE WHEN a.status = 'ON_LEAVE' THEN 1 ELSE 0 END) AS leave_days,
    SUM(CASE WHEN a.status = 'ABSENT' THEN 1 ELSE 0 END) AS absent_days,
    IFNULL(SUM(a.late_minutes), 0) AS total_late_minutes
FROM Employee e
JOIN Department d ON e.dept_id = d.dept_id
LEFT JOIN Attendance a ON e.emp_id = a.emp_id
GROUP BY e.emp_id, e.emp_code, e.full_name, d.dept_name, YEAR(a.att_date), MONTH(a.att_date);

-- ============================================================================
-- REPORT 2: Employee Salary Slip View
-- ============================================================================
CREATE OR REPLACE VIEW vw_employee_salary_slip AS
SELECT
    p.payroll_id,
    e.emp_id,
    e.emp_code,
    e.full_name,
    e.designation,
    d.dept_name,
    p.pay_month,
    p.pay_year,
    s.basic_pay,
    s.hra,
    s.allowances,
    p.working_days,
    p.present_days,
    p.unpaid_leave_days,
    p.late_days,
    p.gross_salary,
    p.tax_deducted,
    p.other_deductions AS pf_deduction,
    p.net_salary,
    p.payment_status,
    p.generated_at
FROM Payroll p
JOIN Employee e ON p.emp_id = e.emp_id
JOIN Department d ON e.dept_id = d.dept_id
JOIN Salary_Structure s ON s.salary_id = (
    SELECT s2.salary_id
    FROM Salary_Structure s2
    WHERE s2.emp_id = p.emp_id
      AND s2.effective_from <= LAST_DAY(STR_TO_DATE(CONCAT(p.pay_year, '-', LPAD(p.pay_month, 2, '0'), '-01'), '%Y-%m-%d'))
    ORDER BY s2.effective_from DESC
    LIMIT 1
);

-- ============================================================================
-- REPORT 3: Late-Marks Report View
-- ============================================================================
CREATE OR REPLACE VIEW vw_late_marks_report AS
SELECT
    e.emp_id,
    e.emp_code,
    e.full_name,
    d.dept_name,
    YEAR(a.att_date) AS att_year,
    MONTH(a.att_date) AS att_month,
    COUNT(a.att_id) AS late_instances,
    SUM(a.late_minutes) AS total_late_minutes,
    MAX(a.late_minutes) AS max_single_delay_mins
FROM Attendance a
JOIN Employee e ON a.emp_id = e.emp_id
JOIN Department d ON e.dept_id = d.dept_id
WHERE a.status = 'LATE'
GROUP BY e.emp_id, e.emp_code, e.full_name, d.dept_name, YEAR(a.att_date), MONTH(a.att_date);
