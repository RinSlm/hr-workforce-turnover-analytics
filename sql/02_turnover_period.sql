-- Текучесть за выбранный период: увольнения / средняя дневная численность * 100.
-- Последний рабочий день включается в дневную численность.

WITH period AS (
    SELECT
        DATE '2024-01-15' AS start_date,
        DATE '2024-02-15' AS end_date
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
        COUNT(e.employee_id) AS headcount
    FROM days d
    LEFT JOIN public.employees e
        ON e.hire_date <= d.report_date
       AND (e.termination_date IS NULL OR e.termination_date >= d.report_date)
    GROUP BY d.report_date
),
headcount_summary AS (
    SELECT
        COUNT(*) AS days_in_period,
        AVG(headcount) AS avg_daily_headcount
    FROM daily_headcount
),
period_exits AS (
    SELECT COUNT(*) AS exits
    FROM public.employees
    CROSS JOIN period
    WHERE termination_date BETWEEN start_date AND end_date
)
SELECT
    days_in_period,
    ROUND(avg_daily_headcount, 2) AS avg_daily_headcount,
    exits,
    ROUND(exits * 100.0 / NULLIF(avg_daily_headcount, 0), 2) AS turnover_pct
FROM headcount_summary
CROSS JOIN period_exits;
