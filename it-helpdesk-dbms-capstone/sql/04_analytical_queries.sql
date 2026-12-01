-- ============================================================================
-- File: sql/04_analytical_queries.sql
-- Purpose: Complex Joins, Window Functions, CTEs, Aggregations & Concurrency Demo
-- ============================================================================

USE it_helpdesk_db;

-- Query 1: SLA Compliance Rate & Average Resolution Time by Priority
SELECT
    t.priority,
    COUNT(*) AS total_tickets,
    SUM(CASE WHEN t.status IN ('Resolved', 'Closed') AND t.resolved_at <= t.due_at THEN 1 ELSE 0 END) AS met_sla_count,
    ROUND(
        100.0 * SUM(CASE WHEN t.status IN ('Resolved', 'Closed') AND t.resolved_at <= t.due_at THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS sla_compliance_pct,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, t.created_at, t.resolved_at)), 1) AS avg_resolution_mins
FROM tickets t
GROUP BY t.priority
ORDER BY FIELD(t.priority, 'Critical', 'High', 'Medium', 'Low');

-- Query 2: Agent Workload & Resolution Efficiency Leaderboard (CTE + JOIN)
WITH agent_metrics AS (
    SELECT
        a.agent_id,
        a.agent_name,
        a.specialization,
        a.tier,
        COUNT(t.ticket_id) AS assigned_total,
        SUM(CASE WHEN t.status IN ('Open', 'InProgress', 'Escalated') THEN 1 ELSE 0 END) AS active_load,
        SUM(CASE WHEN t.status IN ('Resolved', 'Closed') THEN 1 ELSE 0 END) AS resolved_total,
        ROUND(AVG(TIMESTAMPDIFF(MINUTE, t.created_at, t.first_response_at)), 1) AS avg_first_response_mins
    FROM agents a
    LEFT JOIN tickets t ON a.agent_id = t.assigned_agent_id
    GROUP BY a.agent_id, a.agent_name, a.specialization, a.tier
)
SELECT
    *,
    DENSE_RANK() OVER (ORDER BY resolved_total DESC, avg_first_response_mins ASC) AS efficiency_rank
FROM agent_metrics;

-- Query 3: Department-Wise Ticket Backlog & Escalation Breakdown
SELECT
    d.dept_name,
    d.building_block,
    COUNT(t.ticket_id) AS total_incidents,
    SUM(CASE WHEN t.status = 'Escalated' THEN 1 ELSE 0 END) AS escalated_tickets,
    SUM(CASE WHEN t.status IN ('Open', 'InProgress') THEN 1 ELSE 0 END) AS open_backlog
FROM departments d
LEFT JOIN users u ON d.dept_id = u.dept_id
LEFT JOIN tickets t ON u.user_id = t.requester_id
GROUP BY d.dept_id, d.dept_name, d.building_block
ORDER BY total_incidents DESC;

-- Query 4: Asset Reliability Report (Most Frequently Failing Hardware/Infra)
SELECT
    ast.asset_tag,
    ast.asset_type,
    ast.model_name,
    d.dept_name,
    COUNT(t.ticket_id) AS incident_count,
    MAX(t.created_at) AS last_incident_at
FROM assets ast
JOIN departments d ON ast.dept_id = d.dept_id
LEFT JOIN tickets t ON ast.asset_id = t.asset_id
GROUP BY ast.asset_id, ast.asset_tag, ast.asset_type, ast.model_name, d.dept_name
HAVING COUNT(t.ticket_id) >= 1
ORDER BY incident_count DESC;

-- Query 5: Concurrency Control & Transaction Isolation Example
-- Prevents double-assignment when two supervisors assign the same open ticket concurrently
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
START TRANSACTION;
SELECT ticket_id, status, assigned_agent_id
FROM tickets
WHERE ticket_code = 'INC-2026-1005'
FOR UPDATE;

UPDATE tickets
SET assigned_agent_id = 3,
    status = 'InProgress',
    first_response_at = NOW()
WHERE ticket_code = 'INC-2026-1005'
  AND assigned_agent_id IS NULL;
COMMIT;
