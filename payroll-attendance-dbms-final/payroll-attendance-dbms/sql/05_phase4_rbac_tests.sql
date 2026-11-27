-- ============================================================================
-- PHASE 4: SECURITY, RBAC, ACID TRANSACTIONS & TEST SUITE
-- ============================================================================

USE payroll_attendance_db;

-- ============================================================================
-- 1. ROLE-BASED ACCESS CONTROL (RBAC)
-- ============================================================================
DROP ROLE IF EXISTS 'hr_admin_role', 'employee_role';
CREATE ROLE 'hr_admin_role', 'employee_role';

-- HR/Admin: Full privileges + EXECUTE on stored procedures/functions
GRANT SELECT, INSERT, UPDATE, DELETE ON payroll_attendance_db.* TO 'hr_admin_role';
GRANT EXECUTE ON PROCEDURE payroll_attendance_db.sp_generate_payroll TO 'hr_admin_role';
GRANT EXECUTE ON PROCEDURE payroll_attendance_db.sp_run_monthly_payroll_batch TO 'hr_admin_role';
GRANT EXECUTE ON FUNCTION payroll_attendance_db.fn_calculate_tax TO 'hr_admin_role';

-- Employee: Strictly READ-ONLY SELECT access (no INSERT/UPDATE/DELETE/EXECUTE)
GRANT SELECT ON payroll_attendance_db.Department TO 'employee_role';
GRANT SELECT ON payroll_attendance_db.Employee TO 'employee_role';
GRANT SELECT ON payroll_attendance_db.Attendance TO 'employee_role';
GRANT SELECT ON payroll_attendance_db.Employee_Leave TO 'employee_role';
GRANT SELECT ON payroll_attendance_db.Payroll TO 'employee_role';
GRANT SELECT ON payroll_attendance_db.vw_monthly_attendance_summary TO 'employee_role';
GRANT SELECT ON payroll_attendance_db.vw_employee_salary_slip TO 'employee_role';

-- Dedicated MySQL users bound to the Node.js/Express connection pools
DROP USER IF EXISTS 'hr_admin_user'@'localhost';
DROP USER IF EXISTS 'emp_readonly_user'@'localhost';

CREATE USER 'hr_admin_user'@'localhost' IDENTIFIED BY 'HrAdmin@2026';
CREATE USER 'emp_readonly_user'@'localhost' IDENTIFIED BY 'EmpRead@2026';

GRANT 'hr_admin_role' TO 'hr_admin_user'@'localhost';
GRANT 'employee_role' TO 'emp_readonly_user'@'localhost';

SET DEFAULT ROLE ALL TO 'hr_admin_user'@'localhost', 'emp_readonly_user'@'localhost';
FLUSH PRIVILEGES;

-- ============================================================================
-- 2. EXECUTABLE VALID & BOUNDARY VERIFICATION TESTS
-- ============================================================================

-- [TEST 1 - VALID] Transaction with COMMIT: Run November 2026 payroll batch
CALL sp_run_monthly_payroll_batch(11, 2026);
SELECT emp_id, pay_month, pay_year, gross_salary, tax_deducted, net_salary
FROM Payroll WHERE pay_month = 11 AND pay_year = 2026 LIMIT 5;

-- [TEST 2 - BOUNDARY] Check-in at 09:30:00 (0 late mins -> PRESENT) vs 09:31:00 (1 late min -> LATE)
INSERT INTO Attendance (emp_id, att_date, check_in_time, check_out_time, status)
VALUES (3, '2026-11-02', '09:30:00', '18:30:00', 'PRESENT');

INSERT INTO Attendance (emp_id, att_date, check_in_time, check_out_time, status)
VALUES (3, '2026-11-03', '09:31:00', '18:30:00', 'PRESENT');

SELECT emp_id, att_date, check_in_time, late_minutes, status
FROM Attendance WHERE emp_id = 3 AND att_date IN ('2026-11-02', '2026-11-03');

-- [TEST 3 - TRANSACTION ROLLBACK] Mid-transaction rollback preserves original salary
START TRANSACTION;
UPDATE Salary_Structure SET basic_pay = 95000.00 WHERE emp_id = 3;
ROLLBACK;
SELECT emp_id, basic_pay FROM Salary_Structure WHERE emp_id = 3; -- Remains 50000.00

-- ============================================================================
-- 3. INVALID & UNAUTHORIZED TEST CASES (Uncomment individually to verify errors)
-- ============================================================================

-- [TEST 4 - INVALID] Negative Salary Rejection (Expect Error 3819: chk_basic_positive violated)
-- INSERT INTO Salary_Structure (emp_id, basic_pay, hra, allowances, pf_deduction, effective_from)
-- VALUES (3, -5000.00, 1000.00, 500.00, 500.00, '2026-12-01');

-- [TEST 5 - INVALID] Duplicate Attendance Entry (Expect Error 1062: Duplicate entry for uq_emp_att_date)
-- INSERT INTO Attendance (emp_id, att_date, check_in_time, check_out_time, status)
-- VALUES (3, '2026-11-02', '09:15:00', '18:00:00', 'PRESENT');

-- [TEST 6 - INVALID] Overlapping Approved Leave Rejection (Expect Error 1644 from trg_validate_leave_insert)
-- INSERT INTO Employee_Leave (emp_id, leave_type, start_date, end_date, reason, status, approved_by)
-- VALUES (3, 'CASUAL', '2026-08-14', '2026-08-15', 'Duplicate overlap test', 'APPROVED', 1);

-- [TEST 7 - UNAUTHORIZED RBAC] Run logged in as emp_readonly_user (Expect Error 1142: UPDATE command denied)
-- UPDATE Payroll SET net_salary = 999999.00 WHERE emp_id = 3;
