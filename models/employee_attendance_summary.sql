-- Employee attendance summary with department details
-- Co-authored with CoCo

{{
    config(
        materialized='table',
        schema='TRANSFORMATIONS'
    )
}}

WITH employees AS (
    SELECT
        employee_id,
        first_name,
        last_name,
        email,
        department_id,
        hire_date,
        salary,
        is_active
    FROM {{ source('raw', 'employees') }}
),

departments AS (
    SELECT
        department_id,
        department_name,
        location
    FROM {{ source('raw', 'departments') }}
),

attendance AS (
    SELECT
        employee_id,
        attendance_date,
        status,
        hours_worked
    FROM {{ source('raw', 'attendance') }}
),

attendance_agg AS (
    SELECT
        employee_id,
        COUNT(*) AS total_records,
        SUM(CASE WHEN status = 'Present' THEN 1 ELSE 0 END) AS days_present,
        SUM(CASE WHEN status = 'Absent' THEN 1 ELSE 0 END) AS days_absent,
        SUM(hours_worked) AS total_hours_worked,
        AVG(hours_worked) AS avg_hours_per_day
    FROM attendance
    GROUP BY employee_id
)

SELECT
    e.employee_id,
    e.first_name || ' ' || e.last_name AS full_name,
    e.email,
    d.department_name,
    d.location,
    e.hire_date,
    e.salary,
    e.is_active,
    COALESCE(a.total_records, 0) AS total_attendance_records,
    COALESCE(a.days_present, 0) AS days_present,
    COALESCE(a.days_absent, 0) AS days_absent,
    COALESCE(a.total_hours_worked, 0) AS total_hours_worked,
    ROUND(COALESCE(a.avg_hours_per_day, 0), 2) AS avg_hours_per_day,
    CASE
        WHEN a.total_records > 0
        THEN ROUND(a.days_present / a.total_records * 100, 1)
        ELSE 0
    END AS attendance_pct
FROM employees e
LEFT JOIN departments d ON e.department_id = d.department_id
LEFT JOIN attendance_agg a ON e.employee_id = a.employee_id
