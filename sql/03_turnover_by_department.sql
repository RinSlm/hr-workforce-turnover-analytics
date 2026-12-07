-- Сравнение текучести департаментов за основной период отчёта.
-- Для каждого департамента используется его средняя дневная численность.

WITH period AS (
    SELECT
        DATE '2023-01-01' AS start_date,
        DATE '2025-12-31' AS end_date
),
days AS (
    SELECT generate_series(
        start_date::timestamp,
        end_date::timestamp,
        INTERVAL '1 day'
    )::date AS report_date
    FROM period
),
daily_headcount AS (
    SELECT
        d.report_date,
        e.department,
        COUNT(*) FILTER (
            WHERE e.hire_date <= d.report_date
              AND (e.termination_date IS NULL OR e.termination_date >= d.report_date)
        ) AS headcount
    FROM days d
    CROSS JOIN public.employees e
    GROUP BY d.report_date, e.department
),
headcount_summary AS (
    SELECT
        department,
        AVG(headcount) AS avg_daily_headcount
    FROM daily_headcount
    GROUP BY department
),
department_exits AS (
    SELECT
        department,
        COUNT(*) FILTER (
            WHERE termination_date BETWEEN start_date AND end_date
        ) AS exits
    FROM public.employees
    CROSS JOIN period
    GROUP BY department
)
SELECT
    h.department,
    ROUND(h.avg_daily_headcount, 2) AS avg_daily_headcount,
    x.exits,
    ROUND(x.exits * 100.0 / NULLIF(h.avg_daily_headcount, 0), 2) AS turnover_pct
FROM headcount_summary h
JOIN department_exits x ON h.department = x.department
ORDER BY turnover_pct DESC NULLS LAST, h.department;
