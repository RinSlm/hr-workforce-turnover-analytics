-- Добровольная (основная) и общая текучесть за выбранный период.
-- Численность включает последний рабочий день. Приведения к году нет.
-- Для диапазона длиннее 12 календарных месяцев единый процент = NULL.
-- benchmark_eligible = true только для полного 12-месячного окна.
-- Во втором запросе любой диапазон разбит на календарные годы.

WITH period AS (
    SELECT DATE '2025-01-01' AS start_date, DATE '2025-12-31' AS end_date
),
days AS (
    SELECT generate_series(
        start_date::timestamp, end_date::timestamp, INTERVAL '1 day'
    )::date AS report_date
    FROM period
),
daily_counts AS (
    SELECT
        d.report_date,
        COUNT(e.employee_id) AS headcount,
        COUNT(e.employee_id) FILTER (
            WHERE e.termination_date = d.report_date
        ) AS exits,
        COUNT(e.employee_id) FILTER (
            WHERE e.termination_date = d.report_date
              AND e.termination_type = 'Voluntary'
        ) AS voluntary_exits
    FROM days d
    LEFT JOIN public.employees e
        ON e.hire_date <= d.report_date
       AND (e.termination_date IS NULL OR e.termination_date >= d.report_date)
    GROUP BY d.report_date
),
totals AS (
    SELECT COUNT(*) AS days_in_period,
           AVG(headcount) AS avg_daily_headcount,
           SUM(exits) AS exits,
           SUM(voluntary_exits) AS voluntary_exits
    FROM daily_counts
)
SELECT
    p.start_date,
    p.end_date,
    t.days_in_period,
    ROUND(t.avg_daily_headcount, 2) AS avg_daily_headcount,
    t.voluntary_exits,
    t.exits,
    CASE WHEN p.end_date < p.start_date + INTERVAL '12 months'
         THEN ROUND(t.voluntary_exits * 100.0 / NULLIF(t.avg_daily_headcount, 0), 2)
    END AS voluntary_turnover_pct,
    CASE WHEN p.end_date < p.start_date + INTERVAL '12 months'
         THEN ROUND(t.exits * 100.0 / NULLIF(t.avg_daily_headcount, 0), 2)
    END AS overall_turnover_pct,
    p.end_date = (p.start_date + INTERVAL '12 months' - INTERVAL '1 day')::date
        AS benchmark_eligible
FROM totals t
CROSS JOIN period p;


-- Годовые значения: при неполном годе в результате видны фактические даты.
WITH period AS (
    SELECT DATE '2023-01-01' AS start_date, DATE '2025-12-31' AS end_date
),
days AS (
    SELECT generate_series(
        start_date::timestamp, end_date::timestamp, INTERVAL '1 day'
    )::date AS report_date
    FROM period
),
daily_counts AS (
    SELECT
        d.report_date,
        COUNT(e.employee_id) AS headcount,
        COUNT(e.employee_id) FILTER (
            WHERE e.termination_date = d.report_date
        ) AS exits,
        COUNT(e.employee_id) FILTER (
            WHERE e.termination_date = d.report_date
              AND e.termination_type = 'Voluntary'
        ) AS voluntary_exits
    FROM days d
    LEFT JOIN public.employees e
        ON e.hire_date <= d.report_date
       AND (e.termination_date IS NULL OR e.termination_date >= d.report_date)
    GROUP BY d.report_date
)
SELECT
    EXTRACT(YEAR FROM report_date)::int AS report_year,
    MIN(report_date) AS period_start,
    MAX(report_date) AS period_end,
    COUNT(*) AS days_in_period,
    ROUND(AVG(headcount), 2) AS avg_daily_headcount,
    SUM(voluntary_exits) AS voluntary_exits,
    SUM(exits) AS exits,
    ROUND(SUM(voluntary_exits) * 100.0 / NULLIF(AVG(headcount), 0), 2)
        AS voluntary_turnover_pct,
    ROUND(SUM(exits) * 100.0 / NULLIF(AVG(headcount), 0), 2)
        AS overall_turnover_pct
FROM daily_counts
GROUP BY EXTRACT(YEAR FROM report_date)
ORDER BY report_year;
