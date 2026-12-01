const express = require('express');
require('dotenv').config();
const ticketRoutes = require('./routes/tickets');

const app = express();
app.use(express.json());

app.get('/', (req, res) => {
  res.json({
    status: 'Running',
    project: 'IT Helpdesk & Incident Management Database (DBMS Capstone)',
    endpoints: {
      health: 'GET /health',
      all_tickets: 'GET /api/tickets',
      create_ticket: 'POST /api/tickets',
      auto_assign: 'POST /api/tickets/:id/auto-assign',
      sla_analytics: 'GET /api/tickets/analytics/sla'
    }
  });
});

app.get('/health', (req, res) => {
  res.json({ status: 'OK', service: 'IT Helpdesk DBMS API' });
});

app.use('/api/tickets', ticketRoutes);

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => {
  console.log(`IT Helpdesk DBMS server running on http://localhost:${PORT}`);
});