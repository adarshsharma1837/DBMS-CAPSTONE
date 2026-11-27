const mysql = require('mysql2/promise');
require('dotenv').config();

const baseConfig = {
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT) || 3306,
  database: process.env.DB_NAME || 'payroll_attendance_db',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
};

// Pool 1: HR/Admin connection backed by MySQL 'hr_admin_role'
const hrPool = mysql.createPool({
  ...baseConfig,
  user: process.env.HR_DB_USER || 'hr_admin_user',
  password: process.env.HR_DB_PASSWORD || 'HrAdmin@2026'
});

// Pool 2: Employee connection backed by MySQL 'employee_role' (SELECT-only at DB level)
const empPool = mysql.createPool({
  ...baseConfig,
  user: process.env.EMP_DB_USER || 'emp_readonly_user',
  password: process.env.EMP_DB_PASSWORD || 'EmpRead@2026'
});

module.exports = { hrPool, empPool };
