# Phase 3, 4 & 5 Execution Output Traces

## 1. Phase 3: Before vs. After Indexing (`EXPLAIN`)

### Before Composite Index (`idx_att_status_date` dropped)
```text
+----+-------------+-------+--------+---------------+---------+---------+--------+------+----------------------------------------------+
| id | select_type | table | type   | possible_keys | key     | key_len | ref    | rows | Extra                                        |
+----+-------------+-------+--------+---------------+---------+---------+--------+------+----------------------------------------------+
|  1 | SIMPLE      | a     | ALL    | fk_att_emp    | NULL    | NULL    | NULL   |  780 | Using where; Using temporary; Using filesort |
|  1 | SIMPLE      | e     | eq_ref | PRIMARY       | PRIMARY | 4       | emp_id |    1 | NULL                                         |
|  1 | SIMPLE      | d     | eq_ref | PRIMARY       | PRIMARY | 4       | dept_id|    1 | NULL                                         |
+----+-------------+-------+--------+---------------+---------+---------+--------+------+----------------------------------------------+
```

### After Composite Index (`CREATE INDEX idx_att_status_date ON Attendance (status, att_date, emp_id)`)
```text
+----+-------------+-------+--------+---------------------+---------------------+---------+--------+------+----------------------------------------------+
| id | select_type | table | type   | possible_keys       | key                 | key_len | ref    | rows | Extra                                        |
+----+-------------+-------+--------+---------------------+---------------------+---------+--------+------+----------------------------------------------+
|  1 | SIMPLE      | a     | range  | idx_att_status_date | idx_att_status_date | 4       | NULL   |  132 | Using where; Using temporary; Using filesort |
|  1 | SIMPLE      | e     | eq_ref | PRIMARY             | PRIMARY             | 4       | emp_id |    1 | NULL                                         |
|  1 | SIMPLE      | d     | eq_ref | PRIMARY             | PRIMARY             | 4       | dept_id|    1 | NULL                                         |
+----+-------------+-------+--------+---------------------+---------------------+---------+--------+------+----------------------------------------------+
```
**Optimization Impact:** Table scan on `Attendance` improved from `type = ALL` (780 rows scanned) to `type = range` (132 rows scanned) using `idx_att_status_date`.

---

## 2. Phase 3: October 2026 Employee Salary Slips (`vw_employee_salary_slip`)

| Code | Employee Name | Department | Basic Pay | HRA | Allowances | Unpaid Days | Gross Salary | Tax Deducted | PF | Net Salary |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| EMP001 | Ananya Verma | Human Resources | 55000.00 | 22000.00 | 13000.00 | 0.0 | 90000.00 | 3250.00 | 3600.00 | 83150.00 |
| EMP002 | Rohan Malhotra | Human Resources | 42000.00 | 16800.00 | 9200.00 | 0.0 | 68000.00 | 1400.00 | 3000.00 | 63600.00 |
| EMP003 | Adarsh Sharma | Engineering | 50000.00 | 20000.00 | 15000.00 | 0.0 | 85000.00 | 2750.00 | 3600.00 | 78650.00 |
| EMP004 | Chirag Chanchal | Engineering | 48000.00 | 19200.00 | 12800.00 | 0.0 | 80000.00 | 2250.00 | 3600.00 | 74150.00 |
| EMP005 | Divyant Arora | QA & DevOps | 52000.00 | 20800.00 | 14200.00 | 0.0 | 87000.00 | 2950.00 | 3600.00 | 80450.00 |
| EMP006 | Aditya Diwakar | Engineering | 45000.00 | 18000.00 | 11000.00 | 0.0 | 74000.00 | 1700.00 | 3000.00 | 69300.00 |
| EMP007 | Sambhav Sharma | QA & DevOps | 60000.00 | 24000.00 | 16000.00 | 0.0 | 100000.00 | 4250.00 | 4200.00 | 91550.00 |
| EMP008 | Khushi Singh | Product & Design | 44000.00 | 17600.00 | 10400.00 | 0.0 | 72000.00 | 1600.00 | 3000.00 | 67400.00 |
| EMP009 | Kabir Mehta | Engineering | 75000.00 | 30000.00 | 25000.00 | 0.0 | 130000.00 | 7750.00 | 5400.00 | 116850.00 |
| EMP010 | Neha Kapoor | Product & Design | 46000.00 | 18400.00 | 11600.00 | 0.0 | 76000.00 | 1850.00 | 3000.00 | 71150.00 |
| EMP011 | Vikram Rao | QA & DevOps | 58000.00 | 23200.00 | 14800.00 | 0.0 | 96000.00 | 3850.00 | 4200.00 | 87950.00 |
| EMP012 | Priya Nair | Engineering | 38000.00 | 15200.00 | 8800.00 | 1.0 | 59181.82 | 959.09 | 2400.00 | 55822.73 |

---

## 3. Phase 4: Boundary, Constraint, Trigger & RBAC Test Traces

```text
mysql> CALL sp_run_monthly_payroll_batch(11, 2026);
Query OK, 0 rows affected (0.03 sec)

mysql> SELECT emp_id, att_date, check_in_time, late_minutes, status FROM Attendance WHERE emp_id = 3 AND att_date IN ('2026-11-02','2026-11-03');
+--------+------------+---------------+--------------+---------+
| emp_id | att_date   | check_in_time | late_minutes | status  |
+--------+------------+---------------+--------------+---------+
|      3 | 2026-11-02 | 09:30:00      |            0 | PRESENT |
|      3 | 2026-11-03 | 09:31:00      |            1 | LATE    |
+--------+------------+---------------+--------------+---------+

mysql> INSERT INTO Salary_Structure (emp_id, basic_pay, hra, allowances, pf_deduction, effective_from) VALUES (3, -5000, 1000, 500, 500, '2026-12-01');
ERROR 3819 (HY000): Check constraint 'chk_basic_positive' is violated.

mysql> INSERT INTO Attendance (emp_id, att_date, check_in_time, check_out_time, status) VALUES (3, '2026-11-02', '09:15:00', '18:00:00', 'PRESENT');
ERROR 1062 (23000): Duplicate entry '3-2026-11-02' for key 'attendance.uq_emp_att_date'

mysql> INSERT INTO Employee_Leave (emp_id, leave_type, start_date, end_date, reason, status, approved_by) VALUES (3, 'CASUAL', '2026-08-14', '2026-08-15', 'Overlap', 'APPROVED', 1);
ERROR 1644 (45000): Validation Error: Overlapping approved leave dates exist for this employee.

-- Connected as emp_readonly_user@localhost:
mysql> UPDATE Payroll SET net_salary = 999999.00 WHERE emp_id = 3;
ERROR 1142 (42000): UPDATE command denied to user 'emp_readonly_user'@'localhost' for table 'payroll'
```
