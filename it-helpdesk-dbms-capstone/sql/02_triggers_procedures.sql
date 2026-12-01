-- ============================================================================
-- File: sql/02_triggers_procedures.sql
-- Purpose: Automated SLA Due Calculation, Audit Triggers, Stored Procedures & Views
-- ============================================================================

USE it_helpdesk_db;
DELIMITER $$

-- Trigger 1: Auto-calculate SLA due_at BEFORE INSERT if not explicitly provided
CREATE TRIGGER trg_tickets_before_insert
BEFORE INSERT ON tickets
FOR EACH ROW
BEGIN
    DECLARE v_res_hours INT DEFAULT 24;
    SELECT resolution_hours INTO v_res_hours
    FROM sla_policies
    WHERE priority = NEW.priority;

    IF NEW.due_at IS NULL THEN
        SET NEW.due_at = DATE_ADD(NEW.created_at, INTERVAL v_res_hours HOUR);
    END IF;
END$$

-- Trigger 2: Record status & agent transitions in ticket_audit_logs AFTER UPDATE
CREATE TRIGGER trg_tickets_after_update
AFTER UPDATE ON tickets
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status OR IFNULL(OLD.assigned_agent_id, 0) <> IFNULL(NEW.assigned_agent_id, 0) THEN
        INSERT INTO ticket_audit_logs (
            ticket_id, old_status, new_status, old_agent_id, new_agent_id, changed_by, remarks
        ) VALUES (
            NEW.ticket_id,
            OLD.status,
            NEW.status,
            OLD.assigned_agent_id,
            NEW.assigned_agent_id,
            'DB_TRIGGER',
            CONCAT('Transitioned from ', OLD.status, ' to ', NEW.status)
        );
    END IF;
END$$

-- Stored Procedure 1: Assign least-loaded matching active agent safely
CREATE PROCEDURE sp_assign_ticket_auto(IN p_ticket_id INT)
BEGIN
    DECLARE v_team VARCHAR(30);
    DECLARE v_best_agent_id INT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT c.default_team INTO v_team
    FROM tickets t
    JOIN categories c ON t.category_id = c.category_id
    WHERE t.ticket_id = p_ticket_id
    FOR UPDATE;

    SELECT a.agent_id INTO v_best_agent_id
    FROM agents a
    LEFT JOIN tickets tk
        ON a.agent_id = tk.assigned_agent_id
        AND tk.status IN ('Open', 'InProgress', 'Escalated')
    WHERE a.is_active = TRUE
      AND a.specialization = v_team
    GROUP BY a.agent_id, a.max_open_tickets
    HAVING COUNT(tk.ticket_id) < a.max_open_tickets
    ORDER BY COUNT(tk.ticket_id) ASC, a.agent_id ASC
    LIMIT 1;

    IF v_best_agent_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No available agent with capacity for this team';
    END IF;

    UPDATE tickets
    SET assigned_agent_id = v_best_agent_id,
        status = 'InProgress',
        first_response_at = IFNULL(first_response_at, NOW())
    WHERE ticket_id = p_ticket_id;

    COMMIT;
END$$

-- Stored Procedure 2: Escalate breached open tickets to L2/L3
CREATE PROCEDURE sp_escalate_sla_breaches()
BEGIN
    UPDATE tickets
    SET status = 'Escalated'
    WHERE status IN ('Open', 'InProgress')
      AND due_at < NOW();
END$$

DELIMITER ;

-- Reporting View: Live Ticket Queue & SLA Status
CREATE OR REPLACE VIEW vw_live_ticket_sla AS
SELECT
    t.ticket_id,
    t.ticket_code,
    t.subject,
    u.full_name AS requester_name,
    d.dept_name,
    c.category_name,
    t.priority,
    t.status,
    IFNULL(a.agent_name, 'Unassigned') AS agent_name,
    t.created_at,
    t.due_at,
    CASE
        WHEN t.status IN ('Resolved', 'Closed') AND t.resolved_at <= t.due_at THEN 'Met SLA'
        WHEN t.status IN ('Resolved', 'Closed') AND t.resolved_at > t.due_at THEN 'Breached (Resolved)'
        WHEN NOW() > t.due_at THEN 'SLA Breached (Active)'
        ELSE 'Within SLA'
    END AS sla_health
FROM tickets t
JOIN users u ON t.requester_id = u.user_id
JOIN departments d ON u.dept_id = d.dept_id
JOIN categories c ON t.category_id = c.category_id
LEFT JOIN agents a ON t.assigned_agent_id = a.agent_id;
