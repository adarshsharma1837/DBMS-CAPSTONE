-- ============================================================================
-- File: sql/03_seed_data.sql
-- Purpose: Realistic University IT Helpdesk Dataset for Testing & Analytics
-- ============================================================================

USE it_helpdesk_db;

INSERT INTO departments (dept_name, building_block, contact_ext) VALUES
('School of Engineering & Technology', 'Block A', '101'),
('School of Management & Commerce', 'Block B', '102'),
('Central Library & Digital Archive', 'Block C', '103'),
('Campus Network Operations Center', 'Admin Wing', '104'),
('Examination & Registrar Office', 'Admin Wing', '105');

INSERT INTO sla_policies (priority, response_minutes, resolution_hours, escalation_tier) VALUES
('Low', 240, 72, 'L1'),
('Medium', 120, 24, 'L1'),
('High', 45, 8, 'L2'),
('Critical', 15, 2, 'L3');

INSERT INTO categories (category_name, default_team) VALUES
('Wi-Fi & LAN Connectivity', 'Network'),
('Lab Workstation Hardware', 'Hardware'),
('LMS & ERP Portal Access', 'AccessControl'),
('IDE & Compiler Installation', 'Software'),
('Central Database & Exam Server', 'Database');

INSERT INTO users (full_name, email, role, dept_id) VALUES
('Adarsh Sharma', 'adarsh.2501010171@krmu.edu.in', 'Student', 1),
('Dr. Neha Verma', 'neha.verma@krmu.edu.in', 'Faculty', 1),
('Rohan Malhotra', 'rohan.malhotra@krmu.edu.in', 'Student', 2),
('Sunita Kapoor', 'sunita.kapoor@krmu.edu.in', 'Staff', 3),
('Vikramaditya Rao', 'vikram.rao@krmu.edu.in', 'Faculty', 5),
('Ananya Singh', 'ananya.singh@krmu.edu.in', 'Student', 1),
('Karan Mehta', 'karan.mehta@krmu.edu.in', 'Admin', 4);

INSERT INTO agents (agent_name, email, specialization, tier, is_active, max_open_tickets) VALUES
('Arjun Nair', 'arjun.nair@ithelp.krmu.edu.in', 'Network', 'L2', TRUE, 5),
('Priya Menon', 'priya.menon@ithelp.krmu.edu.in', 'Hardware', 'L1', TRUE, 6),
('Siddharth Joshi', 'siddharth.joshi@ithelp.krmu.edu.in', 'Software', 'L1', TRUE, 6),
('Meera Krishnan', 'meera.krishnan@ithelp.krmu.edu.in', 'Database', 'L3', TRUE, 4),
('Devika Pillai', 'devika.pillai@ithelp.krmu.edu.in', 'AccessControl', 'L2', TRUE, 5);

INSERT INTO assets (asset_tag, asset_type, model_name, dept_id, purchase_date, warranty_expiry, status) VALUES
('KRMU-LAB1-PC01', 'Desktop', 'Dell OptiPlex 7010', 1, '2024-07-15', '2027-07-15', 'Active'),
('KRMU-LAB1-PC14', 'Desktop', 'Dell OptiPlex 7010', 1, '2024-07-15', '2027-07-15', 'UnderMaintenance'),
('KRMU-NOC-RTR02', 'Router', 'Cisco ISR 4331', 4, '2023-03-10', '2028-03-10', 'Active'),
('KRMU-EXAM-SRV01', 'Server', 'HPE ProLiant DL380 Gen11', 5, '2024-01-20', '2029-01-20', 'Active'),
('KRMU-LIB-PRJ03', 'Projector', 'Epson EB-X51', 3, '2023-09-01', '2026-09-01', 'Active');

INSERT INTO tickets (
    ticket_code, requester_id, assigned_agent_id, category_id, asset_id,
    priority, status, subject, description, created_at, first_response_at, resolved_at, due_at
) VALUES
('INC-2026-1001', 1, 1, 1, 3, 'High', 'Resolved',
 'Packet loss on Block A Lab Wi-Fi', 'High latency and intermittent drops during DBMS lab session.',
 '2026-11-28 09:15:00', '2026-11-28 09:32:00', '2026-11-28 14:10:00', '2026-11-28 17:15:00'),

('INC-2026-1002', 2, 2, 2, 2, 'Medium', 'InProgress',
 'PC14 Blue Screen on Boot', 'Workstation in CS Lab 1 crashes with MEMORY_MANAGEMENT error.',
 '2026-11-29 10:00:00', '2026-11-29 10:45:00', NULL, '2026-11-30 10:00:00'),

('INC-2026-1003', 5, 4, 5, 4, 'Critical', 'Resolved',
 'Exam Portal DB Deadlock Alert', 'Concurrent grade submission queries timing out on HPE server.',
 '2026-11-29 11:00:00', '2026-11-29 11:08:00', '2026-11-29 12:35:00', '2026-11-29 13:00:00'),

('INC-2026-1004', 3, 5, 3, NULL, 'Low', 'Closed',
 'iCloudEMS Password Reset Locked', 'Account locked after 5 failed login attempts.',
 '2026-11-25 14:20:00', '2026-11-25 15:10:00', '2026-11-25 16:00:00', '2026-11-28 14:20:00'),

('INC-2026-1005', 6, NULL, 4, 1, 'Medium', 'Open',
 'MySQL Workbench & Node.js PATH issue', 'Need admin privileges to configure MySQL CLI tools on PC01.',
 '2026-12-01 08:30:00', NULL, NULL, '2026-12-02 08:30:00'),

('INC-2026-1006', 4, 1, 1, 3, 'High', 'Escalated',
 'Library Digital Archive VLAN Down', 'Digital repository terminals unable to reach local DNS.',
 '2026-11-30 16:00:00', '2026-11-30 16:25:00', NULL, '2026-12-01 00:00:00');

INSERT INTO ticket_comments (ticket_id, author_type, author_id, comment_text, is_internal) VALUES
(1, 'User', 1, 'Ping spikes to 900ms every 2 minutes in Block A.', FALSE),
(1, 'Agent', 1, 'Rebalanced channel interference on Cisco ISR 4331 AP controller.', FALSE),
(2, 'Agent', 2, 'Ran MemTest86; faulty DDR4 DIMM slot identified. Ordering replacement.', TRUE),
(3, 'Agent', 4, 'Added composite index on exam_submissions(student_id, course_id); lock contention cleared.', FALSE),
(6, 'System', NULL, 'Ticket breached 8-hour High-priority SLA window and auto-escalated.', TRUE);

INSERT INTO ticket_audit_logs (ticket_id, old_status, new_status, old_agent_id, new_agent_id, changed_by, remarks) VALUES
(1, 'Open', 'InProgress', NULL, 1, 'SYSTEM', 'Assigned to Network L2'),
(1, 'InProgress', 'Resolved', 1, 1, 'Arjun Nair', 'Channel interference fixed'),
(3, 'Open', 'Resolved', NULL, 4, 'Meera Krishnan', 'Index tuning applied'),
(6, 'InProgress', 'Escalated', 1, 1, 'SLA_MONITOR', 'SLA deadline exceeded');
