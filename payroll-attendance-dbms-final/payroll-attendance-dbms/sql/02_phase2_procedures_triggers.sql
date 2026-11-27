-- ============================================================================
-- PHASE 2: PROCEDURAL IMPLEMENTATION (FUNCTIONS, PROCEDURES & TRIGGERS)
-- ============================================================================

USE payroll_attendance_db;

DELIMITER $$

-- 1. Stored Function: Progressive Monthly Income Tax Calculation
DROP FUNCTION IF EXISTS fn_calculate_tax$$
CREATE FUNCTION fn_calculate_tax(p_gross DECIMAL(10, 2))
RETURNS DECIMAL(10, 2)
DETERMINISTIC
BEGIN
    DECLARE v_tax DECIMAL(10, 2) DEFAULT 0.00;

    IF p_gross <= 40000.00 THEN
        SET v_tax = 0.00;
    ELSEIF p_gross <= 75000.00 THEN
        SET v_tax = (p_gross - 40000.00) * 0.05;
    ELSEIF p_gross <= 120000.00 THEN
        SET v_tax = (35000.00 * 0.05) + ((p_gross - 75000.00) * 0.10);
    ELSE
        SET v_tax = (35000.00 * 0.05) + (45000.00 * 0.10) + ((p_gross - 120000.00) * 0.15);
    END IF;

    RETURN ROUND(v_tax, 2);
END$$

-- 2. Trigger: Reject Overlapping Approved Leave Dates on INSERT
DROP TRIGGER IF EXISTS trg_validate_leave_insert$$
CREATE TRIGGER trg_validate_leave_insert
BEFORE INSERT ON Employee_Leave
FOR EACH ROW
BEGIN
    DECLARE v_overlap_count INT DEFAULT 0;

    SELECT COUNT(*) INTO v_overlap_count
    FROM Employee_Leave
    WHERE emp_id = NEW.emp_id
      AND status = 'APPROVED'
      AND NEW.start_date <= end_date
      AND NEW.end_date >= start_date;

    IF v_overlap_count > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Validation Error: Overlapping approved leave dates exist for this employee.';
    END IF;
END$$

-- 3. Trigger: Reject Overlapping Approved Leave Dates on UPDATE
DROP TRIGGER IF EXISTS trg_validate_leave_update$$
CREATE TRIGGER trg_validate_leave_update
BEFORE UPDATE ON Employee_Leave
FOR EACH ROW
BEGIN
    DECLARE v_overlap_count INT DEFAULT 0;

    IF NEW.status = 'APPROVED' THEN
        SELECT COUNT(*) INTO v_overlap_count
        FROM Employee_Leave
        WHERE emp_id = NEW.emp_id
          AND leave_id <> NEW.leave_id
          AND status = 'APPROVED'
          AND NEW.start_date <= end_date
          AND NEW.end_date >= start_date;

        IF v_overlap_count > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Validation Error: Cannot approve leave overlapping with an existing approved leave.';
        END IF;
    END IF;
END$$

-- 4. Trigger: Validate Attendance Against Approved Leave & Auto-Compute Late Marks
DROP TRIGGER IF EXISTS trg_validate_attendance_insert$$
CREATE TRIGGER trg_validate_attendance_insert
BEFORE INSERT ON Attendance
FOR EACH ROW
BEGIN
    DECLARE v_on_leave INT DEFAULT 0;
    DECLARE v_diff_mins INT DEFAULT 0;

    -- Block working attendance entries if employee has an APPROVED leave on that date
    IF NEW.status <> 'ON_LEAVE' THEN
        SELECT COUNT(*) INTO v_on_leave
        FROM Employee_Leave
        WHERE emp_id = NEW.emp_id
          AND status = 'APPROVED'
          AND NEW.att_date BETWEEN start_date AND end_date;

        IF v_on_leave > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Validation Error: Employee has an approved leave on this date.';
        END IF;
    END IF;

    -- Office shift starts at 09:30:00; auto-calculate late_minutes and status
    IF NEW.check_in_time IS NOT NULL AND NEW.status IN ('PRESENT', 'LATE') THEN
        SET v_diff_mins = TIMESTAMPDIFF(MINUTE, '09:30:00', NEW.check_in_time);
        IF v_diff_mins > 0 THEN
            SET NEW.late_minutes = v_diff_mins;
            SET NEW.status = 'LATE';
        ELSE
            SET NEW.late_minutes = 0;
            SET NEW.status = 'PRESENT';
        END IF;
    END IF;
END$$

-- 5. Stored Procedure: Calculate & Upsert Monthly Payroll for One Employee
DROP PROCEDURE IF EXISTS sp_generate_payroll$$
CREATE PROCEDURE sp_generate_payroll(
    IN p_emp_id INT,
    IN p_month INT,
    IN p_year INT
)
BEGIN
    DECLARE v_basic DECIMAL(10, 2);
    DECLARE v_hra DECIMAL(10, 2);
    DECLARE v_allow DECIMAL(10, 2);
    DECLARE v_pf DECIMAL(10, 2);
    DECLARE v_present_days DECIMAL(4, 1) DEFAULT 0.0;
    DECLARE v_late_days INT DEFAULT 0;
    DECLARE v_unpaid_days DECIMAL(4, 1) DEFAULT 0.0;
    DECLARE v_working_days INT DEFAULT 22;
    DECLARE v_full_package DECIMAL(10, 2);
    DECLARE v_per_day DECIMAL(10, 2);
    DECLARE v_gross DECIMAL(10, 2);
    DECLARE v_tax DECIMAL(10, 2);
    DECLARE v_net DECIMAL(10, 2);
    DECLARE v_period_start DATE;
    DECLARE v_period_end DATE;

    SET v_period_start = STR_TO_DATE(CONCAT(p_year, '-', LPAD(p_month, 2, '0'), '-01'), '%Y-%m-%d');
    SET v_period_end = LAST_DAY(v_period_start);

    -- Fetch latest active salary structure effective on or before the pay period
    SELECT basic_pay, hra, allowances, pf_deduction
    INTO v_basic, v_hra, v_allow, v_pf
    FROM Salary_Structure
    WHERE emp_id = p_emp_id
      AND effective_from <= v_period_end
    ORDER BY effective_from DESC
    LIMIT 1;

    IF v_basic IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payroll Error: No active salary structure found for employee.';
    END IF;

    -- Aggregate present days (PRESENT/LATE = 1.0, HALF_DAY = 0.5) and late count
    SELECT IFNULL(SUM(
        CASE
            WHEN status IN ('PRESENT', 'LATE') THEN 1.0
            WHEN status = 'HALF_DAY' THEN 0.5
            ELSE 0.0
        END
    ), 0.0),
    IFNULL(SUM(CASE WHEN status = 'LATE' THEN 1 ELSE 0 END), 0)
    INTO v_present_days, v_late_days
    FROM Attendance
    WHERE emp_id = p_emp_id
      AND MONTH(att_date) = p_month
      AND YEAR(att_date) = p_year;

    -- Calculate approved UNPAID leave days falling within the pay month
    SELECT IFNULL(SUM(DATEDIFF(
        LEAST(end_date, v_period_end),
        GREATEST(start_date, v_period_start)
    ) + 1), 0.0)
    INTO v_unpaid_days
    FROM Employee_Leave
    WHERE emp_id = p_emp_id
      AND leave_type = 'UNPAID'
      AND status = 'APPROVED'
      AND start_date <= v_period_end
      AND end_date >= v_period_start;

    SET v_full_package = v_basic + v_hra + v_allow;
    SET v_per_day = v_full_package / v_working_days;
    SET v_gross = GREATEST(0.00, ROUND(v_full_package - (v_unpaid_days * v_per_day), 2));
    SET v_tax = fn_calculate_tax(v_gross);
    SET v_net = GREATEST(0.00, ROUND(v_gross - v_tax - v_pf, 2));

    INSERT INTO Payroll (
        emp_id, pay_month, pay_year, working_days, present_days,
        unpaid_leave_days, late_days, gross_salary, tax_deducted,
        other_deductions, net_salary, payment_status
    )
    VALUES (
        p_emp_id, p_month, p_year, v_working_days, v_present_days,
        v_unpaid_days, v_late_days, v_gross, v_tax,
        v_pf, v_net, 'PROCESSED'
    )
    ON DUPLICATE KEY UPDATE
        present_days = VALUES(present_days),
        unpaid_leave_days = VALUES(unpaid_leave_days),
        late_days = VALUES(late_days),
        gross_salary = VALUES(gross_salary),
        tax_deducted = VALUES(tax_deducted),
        other_deductions = VALUES(other_deductions),
        net_salary = VALUES(net_salary),
        generated_at = CURRENT_TIMESTAMP;
END$$

-- 6. Stored Procedure: Atomic Batch Payroll Run with ACID Transaction (COMMIT / ROLLBACK)
DROP PROCEDURE IF EXISTS sp_run_monthly_payroll_batch$$
CREATE PROCEDURE sp_run_monthly_payroll_batch(
    IN p_month INT,
    IN p_year INT
)
BEGIN
    DECLARE v_done INT DEFAULT FALSE;
    DECLARE v_emp_id INT;

    DECLARE emp_cursor CURSOR FOR
        SELECT emp_id FROM Employee WHERE is_active = TRUE;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        OPEN emp_cursor;
        read_loop: LOOP
            FETCH emp_cursor INTO v_emp_id;
            IF v_done THEN
                LEAVE read_loop;
            END IF;
            CALL sp_generate_payroll(v_emp_id, p_month, p_year);
        END LOOP;
        CLOSE emp_cursor;
    COMMIT;
END$$

DELIMITER ;
