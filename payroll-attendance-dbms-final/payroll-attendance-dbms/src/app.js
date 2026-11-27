const express = require('express');
const cors = require('cors');
const path = require('path');
require('dotenv').config();

const { hrPool, empPool } = require('./config/db');
const { authenticateUser, requireHrAdmin } = require('./middleware/auth');

const app = express();
app.use(cors());
app.use(express.json());
app.use(express.static(path.join(__dirname, '..', 'public')));

// ============================================================================
// AUTH ROUTE
// ============================================================================
app.post('/api/auth/login', async (req, res) => {
  try {
    const { email, password } = req.body;
    const [rows] = await empPool.execute(
      `SELECT e.emp_id, e.emp_code, e.full_name, e.email, e.designation, e.system_role, d.dept_name
       FROM Employee e
       JOIN Department d ON e.dept_id = d.dept_id
       WHERE e.email = ? AND e.password_hash = ? AND e.is_active = TRUE`,
      [email, password]
    );

    if (rows.length === 0) {
      return res.status(401).json({ error: 'Invalid email or password.' });
    }

    res.json({ user: rows[0] });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ============================================================================
// EMPLOYEE SELF-SERVICE ROUTES (Uses read-only 'empPool' scoped to req.user.emp_id)
// ============================================================================
app.get('/api/me/attendance', authenticateUser, async (req, res) => {
  try {
    const [rows] = await empPool.execute(
      `SELECT att_date, check_in_time, check_out_time, late_minutes, status
       FROM Attendance
       WHERE emp_id = ?
       ORDER BY att_date DESC
       LIMIT 60`,
      [req.user.emp_id]
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.get('/api/me/salary-slips', authenticateUser, async (req, res) => {
  try {
    const [rows] = await empPool.execute(
      `SELECT * FROM vw_employee_salary_slip
       WHERE emp_id = ?
       ORDER BY pay_year DESC, pay_month DESC`,
      [req.user.emp_id]
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ============================================================================
// HR / ADMIN ROUTES (Uses 'hrPool' with Procedures, Triggers & ACID Transactions)
// ============================================================================
app.get('/api/hr/employees', authenticateUser, requireHrAdmin, async (req, res) => {
  try {
    const [rows] = await hrPool.execute(
      `SELECT e.emp_id, e.emp_code, e.full_name, e.email, e.designation, e.system_role,
              d.dept_name, s.basic_pay, s.hra, s.allowances, s.pf_deduction
       FROM Employee e
       JOIN Department d ON e.dept_id = d.dept_id
       LEFT JOIN Salary_Structure s ON s.salary_id = (
           SELECT s2.salary_id FROM Salary_Structure s2
           WHERE s2.emp_id = e.emp_id ORDER BY s2.effective_from DESC LIMIT 1
       )
       ORDER BY e.emp_id`
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Transactional Employee + Initial Salary Structure Creation (COMMIT / ROLLBACK)
app.post('/api/hr/employees', authenticateUser, requireHrAdmin, async (req, res) => {
  const conn = await hrPool.getConnection();
  try {
    const {
      emp_code, full_name, email, phone, dept_id, designation,
      system_role, hire_date, basic_pay, hra, allowances, pf_deduction
    } = req.body;

    await conn.beginTransaction();

    const [empResult] = await conn.execute(
      `INSERT INTO Employee (emp_code, full_name, email, phone, dept_id, designation, system_role, hire_date)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [emp_code, full_name, email, phone || null, Number(dept_id), designation, system_role || 'EMPLOYEE', hire_date]
    );

    await conn.execute(
      `INSERT INTO Salary_Structure (emp_id, basic_pay, hra, allowances, pf_deduction, effective_from)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [empResult.insertId, Number(basic_pay), Number(hra), Number(allowances || 0), Number(pf_deduction || 0), hire_date]
    );

    await conn.commit();
    res.status(201).json({ message: 'Employee and salary structure committed.', emp_id: empResult.insertId });
  } catch (err) {
    await conn.rollback();
    res.status(400).json({ error: err.sqlMessage || err.message });
  } finally {
    conn.release();
  }
});

// Mark Daily Attendance (Triggers trg_validate_attendance_insert)
app.post('/api/hr/attendance', authenticateUser, requireHrAdmin, async (req, res) => {
  try {
    const { emp_id, att_date, check_in_time, check_out_time, status } = req.body;
    await hrPool.execute(
      `INSERT INTO Attendance (emp_id, att_date, check_in_time, check_out_time, status)
       VALUES (?, ?, ?, ?, ?)`,
      [Number(emp_id), att_date, check_in_time || null, check_out_time || null, status || 'PRESENT']
    );
    res.status(201).json({ message: 'Attendance recorded and validated via trigger.' });
  } catch (err) {
    res.status(400).json({ error: err.sqlMessage || err.message });
  }
});

// Approve / Create Leave (Triggers trg_validate_leave_insert)
app.post('/api/hr/leaves', authenticateUser, requireHrAdmin, async (req, res) => {
  try {
    const { emp_id, leave_type, start_date, end_date, reason, status } = req.body;
    await hrPool.execute(
      `INSERT INTO Employee_Leave (emp_id, leave_type, start_date, end_date, reason, status, approved_by)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [Number(emp_id), leave_type, start_date, end_date, reason, status || 'APPROVED', req.user.emp_id]
    );
    res.status(201).json({ message: 'Leave entry validated and saved.' });
  } catch (err) {
    res.status(400).json({ error: err.sqlMessage || err.message });
  }
});

// Run Atomic Monthly Batch Payroll via Stored Procedure
app.post('/api/hr/payroll/run', authenticateUser, requireHrAdmin, async (req, res) => {
  try {
    const { month, year } = req.body;
    await hrPool.execute('CALL sp_run_monthly_payroll_batch(?, ?)', [Number(month), Number(year)]);
    res.json({ message: `Payroll batch committed for ${month}/${year}.` });
  } catch (err) {
    res.status(400).json({ error: err.sqlMessage || err.message });
  }
});

// Phase 3 Reports API
app.get('/api/hr/reports/:type', authenticateUser, requireHrAdmin, async (req, res) => {
  try {
    const month = Number(req.query.month) || 10;
    const year = Number(req.query.year) || 2026;
    const { type } = req.params;

    if (type === 'attendance') {
      const [rows] = await hrPool.execute(
        'SELECT * FROM vw_monthly_attendance_summary WHERE att_month = ? AND att_year = ? ORDER BY emp_code',
        [month, year]
      );
      return res.json(rows);
    }
    if (type === 'payroll') {
      const [rows] = await hrPool.execute(
        'SELECT * FROM vw_employee_salary_slip WHERE pay_month = ? AND pay_year = ? ORDER BY emp_code',
        [month, year]
      );
      return res.json(rows);
    }
    if (type === 'latemarks') {
      const [rows] = await hrPool.execute(
        'SELECT * FROM vw_late_marks_report WHERE att_month = ? AND att_year = ? ORDER BY total_late_minutes DESC',
        [month, year]
      );
      return res.json(rows);
    }

    res.status(400).json({ error: 'Unknown report type.' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => {
  console.log(`Payroll & Attendance DBMS Server running at http://localhost:${PORT}`);
});
