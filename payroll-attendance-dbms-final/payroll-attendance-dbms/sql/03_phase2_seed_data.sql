-- ============================================================================
-- PHASE 2: REALISTIC SAMPLE DATA (12 EMPLOYEES ACROSS 3 MONTHS: AUG - OCT 2026)
-- ============================================================================

USE payroll_attendance_db;

-- 1. Departments
INSERT INTO Department (dept_name, location) VALUES
('Engineering', 'Gurugram Tower A'),
('Human Resources', 'Gurugram Tower B'),
('QA & DevOps', 'Bengaluru Tech Park'),
('Product & Design', 'Gurugram Tower A');

-- 2. Employees (12 Employees: 2 HR_ADMIN + 10 EMPLOYEE)
INSERT INTO Employee (emp_code, full_name, email, phone, dept_id, designation, system_role, password_hash, hire_date) VALUES
('EMP001', 'Ananya Verma',    'ananya.verma@nexacorp.in',   '9811001101', 2, 'HR Manager',             'HR_ADMIN', 'admin123', '2024-01-15'),
('EMP002', 'Rohan Malhotra',  'rohan.malhotra@nexacorp.in', '9811001102', 2, 'Payroll Specialist',     'HR_ADMIN', 'admin123', '2024-03-10'),
('EMP003', 'Adarsh Sharma',   'adarsh.sharma@nexacorp.in',  '9811001103', 1, 'Full-Stack Developer',   'EMPLOYEE', 'emp123',   '2025-06-01'),
('EMP004', 'Chirag Chanchal', 'chirag.c@nexacorp.in',       '9811001104', 1, 'Backend Engineer',       'EMPLOYEE', 'emp123',   '2025-06-01'),
('EMP005', 'Divyant Arora',   'divyant.a@nexacorp.in',      '9811001105', 3, 'DevOps Engineer',        'EMPLOYEE', 'emp123',   '2025-02-12'),
('EMP006', 'Aditya Diwakar',  'aditya.d@nexacorp.in',       '9811001106', 1, 'Frontend Developer',     'EMPLOYEE', 'emp123',   '2025-04-20'),
('EMP007', 'Sambhav Sharma',  'sambhav.s@nexacorp.in',      '9811001107', 3, 'QA Automation Lead',     'EMPLOYEE', 'emp123',   '2024-11-05'),
('EMP008', 'Khushi Singh',    'khushi.singh@nexacorp.in',   '9811001108', 4, 'UI/UX Designer',         'EMPLOYEE', 'emp123',   '2025-01-18'),
('EMP009', 'Kabir Mehta',     'kabir.mehta@nexacorp.in',    '9811001109', 1, 'Senior Systems Engineer','EMPLOYEE', 'emp123',   '2023-08-01'),
('EMP010', 'Neha Kapoor',     'neha.kapoor@nexacorp.in',    '9811001110', 4, 'Product Analyst',        'EMPLOYEE', 'emp123',   '2024-09-14'),
('EMP011', 'Vikram Rao',      'vikram.rao@nexacorp.in',     '9811001111', 3, 'Cloud Security Engineer','EMPLOYEE', 'emp123',   '2024-05-22'),
('EMP012', 'Priya Nair',      'priya.nair@nexacorp.in',     '9811001112', 1, 'Software Engineer',      'EMPLOYEE', 'emp123',   '2025-07-01');

-- 3. Salary Structures
INSERT INTO Salary_Structure (emp_id, basic_pay, hra, allowances, pf_deduction, effective_from) VALUES
(1,  55000.00, 22000.00, 13000.00, 3600.00, '2026-01-01'),
(2,  42000.00, 16800.00,  9200.00, 3000.00, '2026-01-01'),
(3,  50000.00, 20000.00, 15000.00, 3600.00, '2026-01-01'),
(4,  48000.00, 19200.00, 12800.00, 3600.00, '2026-01-01'),
(5,  52000.00, 20800.00, 14200.00, 3600.00, '2026-01-01'),
(6,  45000.00, 18000.00, 11000.00, 3000.00, '2026-01-01'),
(7,  60000.00, 24000.00, 16000.00, 4200.00, '2026-01-01'),
(8,  44000.00, 17600.00, 10400.00, 3000.00, '2026-01-01'),
(9,  75000.00, 30000.00, 25000.00, 5400.00, '2026-01-01'),
(10, 46000.00, 18400.00, 11600.00, 3000.00, '2026-01-01'),
(11, 58000.00, 23200.00, 14800.00, 4200.00, '2026-01-01'),
(12, 38000.00, 15200.00,  8800.00, 2400.00, '2026-01-01');

-- 4. Approved & Pending Leaves across Aug, Sep, Oct 2026
INSERT INTO Employee_Leave (emp_id, leave_type, start_date, end_date, reason, status, approved_by) VALUES
(3,  'CASUAL', '2026-08-14', '2026-08-14', 'Family function in Delhi', 'APPROVED', 1),
(4,  'UNPAID', '2026-08-20', '2026-08-21', 'Extended personal travel', 'APPROVED', 1),
(6,  'SICK',   '2026-09-08', '2026-09-09', 'Viral fever',              'APPROVED', 1),
(8,  'UNPAID', '2026-09-17', '2026-09-18', 'Personal commitment',      'APPROVED', 2),
(10, 'EARNED', '2026-10-12', '2026-10-14', 'Outstation vacation',      'APPROVED', 1),
(12, 'UNPAID', '2026-10-22', '2026-10-22', 'Urgent home work',         'APPROVED', 2),
(5,  'CASUAL', '2026-11-25', '2026-11-26', 'Upcoming leave request',   'PENDING',  NULL);

-- 5. Generate 3 Full Months of Realistic Weekday Attendance (Aug 1 - Oct 31, 2026)
DELIMITER $$
DROP PROCEDURE IF EXISTS sp_seed_3_months_attendance$$
CREATE PROCEDURE sp_seed_3_months_attendance()
BEGIN
    DECLARE v_curr_date DATE DEFAULT '2026-08-01';
    DECLARE v_end_date  DATE DEFAULT '2026-10-31';
    DECLARE v_emp INT;
    DECLARE v_leave_cnt INT;
    DECLARE v_checkin TIME;

    WHILE v_curr_date <= v_end_date DO
        -- Skip Sundays (1) and Saturdays (7)
        IF DAYOFWEEK(v_curr_date) NOT IN (1, 7) THEN
            SET v_emp = 1;
            WHILE v_emp <= 12 DO
                SELECT COUNT(*) INTO v_leave_cnt
                FROM Employee_Leave
                WHERE emp_id = v_emp
                  AND status = 'APPROVED'
                  AND v_curr_date BETWEEN start_date AND end_date;

                IF v_leave_cnt > 0 THEN
                    INSERT INTO Attendance (emp_id, att_date, check_in_time, check_out_time, status)
                    VALUES (v_emp, v_curr_date, NULL, NULL, 'ON_LEAVE');
                ELSE
                    -- Trigger trg_validate_attendance_insert automatically sets LATE & late_minutes
                    IF ((v_emp + DAY(v_curr_date)) % 9 = 0) THEN
                        SET v_checkin = '09:48:00';
                    ELSEIF ((v_emp * 3 + DAY(v_curr_date)) % 13 = 0) THEN
                        SET v_checkin = '10:05:00';
                    ELSE
                        SET v_checkin = '09:22:00';
                    END IF;

                    INSERT INTO Attendance (emp_id, att_date, check_in_time, check_out_time, status)
                    VALUES (v_emp, v_curr_date, v_checkin, '18:30:00', 'PRESENT');
                END IF;

                SET v_emp = v_emp + 1;
            END WHILE;
        END IF;
        SET v_curr_date = DATE_ADD(v_curr_date, INTERVAL 1 DAY);
    END WHILE;
END$$
DELIMITER ;

CALL sp_seed_3_months_attendance();
DROP PROCEDURE sp_seed_3_months_attendance;

-- 6. Generate Payroll for All 12 Employees Across All 3 Months
CALL sp_run_monthly_payroll_batch(8, 2026);
CALL sp_run_monthly_payroll_batch(9, 2026);
CALL sp_run_monthly_payroll_batch(10, 2026);
