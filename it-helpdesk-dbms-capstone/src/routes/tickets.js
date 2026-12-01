const express = require('express');
const router = express.Router();
const pool = require('../db');

// GET /api/tickets - Fetch live SLA view with optional status/priority filter
router.get('/', async (req, res) => {
  try {
    const { status, priority } = req.query;
    let sql = 'SELECT * FROM vw_live_ticket_sla WHERE 1=1';
    const params = [];

    if (status) {
      sql += ' AND status = ?';
      params.push(status);
    }
    if (priority) {
      sql += ' AND priority = ?';
      params.push(priority);
    }
    sql += ' ORDER BY created_at DESC';

    const [rows] = await pool.query(sql, params);
    res.json({ count: rows.length, tickets: rows });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// POST /api/tickets - Create new ticket (Trigger auto-sets SLA due_at)
router.post('/', async (req, res) => {
  try {
    const { ticket_code, requester_id, category_id, asset_id, priority, subject, description } = req.body;
    const [result] = await pool.query(
      `INSERT INTO tickets (ticket_code, requester_id, category_id, asset_id, priority, subject, description)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [ticket_code, requester_id, category_id, asset_id || null, priority || 'Medium', subject, description]
    );
    res.status(201).json({ message: 'Ticket created', ticket_id: result.insertId });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// POST /api/tickets/:id/auto-assign - Invoke ACID stored procedure
router.post('/:id/auto-assign', async (req, res) => {
  try {
    const ticketId = Number(req.params.id);
    await pool.query('CALL sp_assign_ticket_auto(?)', [ticketId]);
    const [updated] = await pool.query('SELECT * FROM vw_live_ticket_sla WHERE ticket_id = ?', [ticketId]);
    res.json({ message: 'Agent assigned atomically', ticket: updated[0] });
  } catch (err) {
    res.status(409).json({ error: err.message });
  }
});

// GET /api/tickets/analytics/sla - Aggregated SLA compliance report
router.get('/analytics/sla', async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        priority,
        COUNT(*) AS total_tickets,
        SUM(CASE WHEN status IN ('Resolved', 'Closed') AND resolved_at <= due_at THEN 1 ELSE 0 END) AS met_sla,
        ROUND(AVG(TIMESTAMPDIFF(MINUTE, created_at, resolved_at)), 1) AS avg_resolution_mins
      FROM tickets
      GROUP BY priority
    `);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
