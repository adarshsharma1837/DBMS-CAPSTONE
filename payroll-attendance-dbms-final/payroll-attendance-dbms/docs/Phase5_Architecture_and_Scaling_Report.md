# Phase 5: System Architecture & Enterprise Scaling Report

## 1. End-to-End Connected Architecture
The application binds a single immutable 3NF MySQL schema (`payroll_attendance_db`) to a Node.js/Express REST API and a role-aware web portal:
- **Database-Enforced RBAC:** Express maintains two separate connection pools (`hrPool` authenticated as `hr_admin_user` and `empPool` authenticated as `emp_readonly_user`), ensuring employee endpoints physically cannot execute write statements even if application logic were bypassed.
- **Database-Centric Business Rules:** Tax brackets (`fn_calculate_tax`), pro-rata unpaid leave deductions (`sp_generate_payroll`), late-mark calculations (`trg_validate_attendance_insert`), and leave overlap checks (`trg_validate_leave_insert`) execute inside MySQL so data integrity holds across both SQL scripts and API clients.

## 2. Scaling from a Mid-Sized IT Firm (50–500 Staff) to an Enterprise (50,000+ Staff)
1. **Read/Write Splitting with Read Replicas:** Route analytical reporting queries (`vw_monthly_attendance_summary`, `vw_late_marks_report`, `vw_employee_salary_slip`) to asynchronous MySQL read replicas while keeping transactional payroll batches (`sp_run_monthly_payroll_batch`) on the primary write instance.
2. **Range Partitioning on High-Growth Tables:** Partition `Attendance` and `Payroll` by year (`PARTITION BY RANGE (YEAR(att_date))`) so monthly payroll and late-mark queries prune historical partitions and scan only current-year rows.
3. **Asynchronous Biometric Ingestion Queue:** Replace synchronous check-in HTTP requests with an event-driven queue (Redis / Kafka + worker consumers) to absorb morning shift check-in spikes (09:15–09:45) without exhausting database connection pools.
4. **Chunked Payroll Batch Processing:** Upgrade `sp_run_monthly_payroll_batch` to process employees in department-scoped batches of 500 records per transaction to minimize InnoDB row-lock contention during month-end runs.
