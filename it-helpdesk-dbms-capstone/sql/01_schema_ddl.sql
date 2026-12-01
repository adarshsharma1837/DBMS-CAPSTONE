-- ============================================================================
-- Project 7: IT Helpdesk & Incident Management Database
-- File: sql/01_schema_ddl.sql
-- Purpose: Normalized 3NF Relational Schema, Keys, Constraints & Indexes
-- ============================================================================

DROP DATABASE IF EXISTS it_helpdesk_db;
CREATE DATABASE it_helpdesk_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE it_helpdesk_db;

-- 1. Department Master Table
CREATE TABLE departments (
    dept_id INT AUTO_INCREMENT PRIMARY KEY,
    dept_name VARCHAR(80) NOT NULL UNIQUE,
    building_block VARCHAR(40) NOT NULL,
    contact_ext VARCHAR(10) NOT NULL
) ENGINE=InnoDB;

-- 2. Users (Requesters & Admins)
CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    role ENUM('Student', 'Faculty', 'Staff', 'Admin') NOT NULL DEFAULT 'Student',
    dept_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_user_dept FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 3. Support Agents
CREATE TABLE agents (
    agent_id INT AUTO_INCREMENT PRIMARY KEY,
    agent_name VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    specialization ENUM('Network', 'Hardware', 'Software', 'Database', 'AccessControl') NOT NULL,
    tier ENUM('L1', 'L2', 'L3') NOT NULL DEFAULT 'L1',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    max_open_tickets INT NOT NULL DEFAULT 5 CHECK (max_open_tickets BETWEEN 1 AND 20)
) ENGINE=InnoDB;

-- 4. Issue Categories & SLA Policy Lookup (3NF Separation)
CREATE TABLE categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(80) NOT NULL UNIQUE,
    default_team ENUM('Network', 'Hardware', 'Software', 'Database', 'AccessControl') NOT NULL
) ENGINE=InnoDB;

CREATE TABLE sla_policies (
    sla_id INT AUTO_INCREMENT PRIMARY KEY,
    priority ENUM('Low', 'Medium', 'High', 'Critical') NOT NULL UNIQUE,
    response_minutes INT NOT NULL CHECK (response_minutes > 0),
    resolution_hours INT NOT NULL CHECK (resolution_hours > 0),
    escalation_tier ENUM('L1', 'L2', 'L3') NOT NULL
) ENGINE=InnoDB;

-- 5. IT Assets Inventory
CREATE TABLE assets (
    asset_id INT AUTO_INCREMENT PRIMARY KEY,
    asset_tag VARCHAR(30) NOT NULL UNIQUE,
    asset_type ENUM('Laptop', 'Desktop', 'Router', 'Switch', 'Projector', 'Server') NOT NULL,
    model_name VARCHAR(100) NOT NULL,
    dept_id INT NOT NULL,
    purchase_date DATE NOT NULL,
    warranty_expiry DATE NOT NULL,
    status ENUM('Active', 'UnderMaintenance', 'Retired') NOT NULL DEFAULT 'Active',
    CONSTRAINT fk_asset_dept FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 6. Tickets (Core Incident Table)
CREATE TABLE tickets (
    ticket_id INT AUTO_INCREMENT PRIMARY KEY,
    ticket_code VARCHAR(20) NOT NULL UNIQUE,
    requester_id INT NOT NULL,
    assigned_agent_id INT NULL,
    category_id INT NOT NULL,
    asset_id INT NULL,
    priority ENUM('Low', 'Medium', 'High', 'Critical') NOT NULL DEFAULT 'Medium',
    status ENUM('Open', 'InProgress', 'WaitingOnUser', 'Escalated', 'Resolved', 'Closed') NOT NULL DEFAULT 'Open',
    subject VARCHAR(160) NOT NULL,
    description TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    first_response_at DATETIME NULL,
    resolved_at DATETIME NULL,
    due_at DATETIME NOT NULL,
    CONSTRAINT fk_ticket_requester FOREIGN KEY (requester_id) REFERENCES users(user_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ticket_agent FOREIGN KEY (assigned_agent_id) REFERENCES agents(agent_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_ticket_category FOREIGN KEY (category_id) REFERENCES categories(category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ticket_asset FOREIGN KEY (asset_id) REFERENCES assets(asset_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_ticket_priority_sla FOREIGN KEY (priority) REFERENCES sla_policies(priority)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_ticket_timeline CHECK (resolved_at IS NULL OR resolved_at >= created_at)
) ENGINE=InnoDB;

-- 7. Ticket Comments / Worklog
CREATE TABLE ticket_comments (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,
    ticket_id INT NOT NULL,
    author_type ENUM('User', 'Agent', 'System') NOT NULL,
    author_id INT NULL,
    comment_text TEXT NOT NULL,
    is_internal BOOLEAN NOT NULL DEFAULT FALSE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_comment_ticket FOREIGN KEY (ticket_id) REFERENCES tickets(ticket_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- 8. Audit Log & Escalation History
CREATE TABLE ticket_audit_logs (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    ticket_id INT NOT NULL,
    old_status VARCHAR(30) NULL,
    new_status VARCHAR(30) NOT NULL,
    old_agent_id INT NULL,
    new_agent_id INT NULL,
    changed_by VARCHAR(80) NOT NULL,
    remarks VARCHAR(255) NULL,
    changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_audit_ticket FOREIGN KEY (ticket_id) REFERENCES tickets(ticket_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- Performance Indexes
CREATE INDEX idx_tickets_status_priority ON tickets(status, priority);
CREATE INDEX idx_tickets_agent_status ON tickets(assigned_agent_id, status);
CREATE INDEX idx_tickets_due_at ON tickets(due_at);
CREATE INDEX idx_comments_ticket ON ticket_comments(ticket_id, created_at);
