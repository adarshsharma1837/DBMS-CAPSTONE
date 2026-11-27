const { empPool } = require('../config/db');

async function authenticateUser(req, res, next) {
  try {
    const empId = Number(req.headers['x-emp-id']);
    if (!empId) {
      return res.status(401).json({ error: 'Missing x-emp-id authentication header.' });
    }

    const [rows] = await empPool.execute(
      'SELECT emp_id, emp_code, full_name, email, dept_id, designation, system_role FROM Employee WHERE emp_id = ? AND is_active = TRUE',
      [empId]
    );

    if (rows.length === 0) {
      return res.status(401).json({ error: 'Invalid or inactive employee account.' });
    }

    req.user = rows[0];
    next();
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
}

function requireHrAdmin(req, res, next) {
  if (req.user.system_role !== 'HR_ADMIN') {
    return res.status(403).json({
      error: 'RBAC Denied: HR_ADMIN privileges required for this operation.'
    });
  }
  next();
}

module.exports = { authenticateUser, requireHrAdmin };
