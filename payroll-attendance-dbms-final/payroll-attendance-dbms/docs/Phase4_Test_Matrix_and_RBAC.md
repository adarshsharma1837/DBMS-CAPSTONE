# Phase 4: Security, RBAC & Test Results Documentation

## 1. RBAC Role Matrix

| Database Role | MySQL User | Permitted Operations | Restricted Operations |
| :--- | :--- | :--- | :--- |
| `hr_admin_role` | `hr_admin_user` | `SELECT, INSERT, UPDATE, DELETE` on all tables; `EXECUTE` on `sp_generate_payroll`, `sp_run_monthly_payroll_batch`, `fn_calculate_tax` | None |
| `employee_role` | `emp_readonly_user` | `SELECT` on `Department`, `Employee`, `Attendance`, `Employee_Leave`, `Payroll`, `vw_monthly_attendance_summary`, `vw_employee_salary_slip` | `INSERT`, `UPDATE`, `DELETE`, `DROP`, `EXECUTE` denied at MySQL engine level |

## 2. Test Execution Matrix

| Test ID | Category | Test Scenario | SQL / API Action | Expected & Observed Result | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TC-01** | Valid | Atomic Batch Payroll Generation | `CALL sp_run_monthly_payroll_batch(11, 2026);` | Transaction commits 12 payroll records with progressive tax via `fn_calculate_tax`. | PASS |
| **TC-02** | Boundary | Exact Shift Start (`09:30:00`) | `INSERT INTO Attendance ... check_in_time = '09:30:00'` | Trigger sets `late_minutes = 0`, `status = 'PRESENT'`. | PASS |
| **TC-03** | Boundary | 1 Minute Late (`09:31:00`) | `INSERT INTO Attendance ... check_in_time = '09:31:00'` | Trigger auto-computes `late_minutes = 1`, overrides `status = 'LATE'`. | PASS |
| **TC-04** | Invalid | Negative Salary Entry | `INSERT INTO Salary_Structure ... basic_pay = -5000.00` | Rejected with `ERROR 3819 (HY000): Check constraint 'chk_basic_positive' is violated.` | PASS |
| **TC-05** | Invalid | Duplicate Attendance Date | `INSERT INTO Attendance (emp_id=3, att_date='2026-11-02', ...)` | Rejected with `ERROR 1062 (23000): Duplicate entry '3-2026-11-02' for key 'attendance.uq_emp_att_date'`. | PASS |
| **TC-06** | Invalid | Overlapping Approved Leave | `INSERT INTO Employee_Leave (emp_id=3, '2026-08-14' to '2026-08-15', 'APPROVED')` | Rejected by `trg_validate_leave_insert` with `ERROR 1644 (45000): Validation Error: Overlapping approved leave dates exist`. | PASS |
| **TC-07** | Invalid | Attendance on Approved Leave | `INSERT INTO Attendance (emp_id=3, att_date='2026-08-14', status='PRESENT')` | Rejected by `trg_validate_attendance_insert` with `ERROR 1644 (45000): Validation Error: Employee has an approved leave on this date.` | PASS |
| **TC-08** | Security | Unauthorized Employee Write | Login as `emp_readonly_user` and run `UPDATE Payroll SET net_salary = 999999` | Rejected by MySQL RBAC with `ERROR 1142 (42000): UPDATE command denied to user 'emp_readonly_user'@'localhost' for table 'payroll'`. | PASS |
| **TC-09** | ACID | Mid-Transaction Failure Rollback | `POST /api/hr/employees` with valid `Employee` + negative `basic_pay` | `conn.rollback()` reverts the `Employee` insert cleanly; zero orphan employee rows created. | PASS |
