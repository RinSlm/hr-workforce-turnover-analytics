-- Месячная динамика численности, приёмов и увольнений.
-- Добровольная и общая текучесть относятся к месяцу, без приведения к году.
-- Годовой отраслевой ориентир к месячным значениям не применяется.
-- Средняя дневная численность включает последний рабочий день.
-- Начальная и конечная численность отражают состояние до/после событий периода.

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
daily_counts AS (
    SELECT
        d.report_date,
        COUNT(e.employee_id) AS headcount_day,
        COUNT(e.employee_id) FILTER (
            WHERE e.hire_date = d.report_date
        ) AS hires,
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
monthly_summary AS (
    SELECT
        DATE_TRUNC('month', report_date)::date AS report_month,
        MIN(report_date) AS first_day,
        MAX(report_date) AS last_day,
        COUNT(*) AS days_in_period,
        SUM(hires) AS hires,
        SUM(exits) AS exits,
        SUM(voluntary_exits) AS voluntary_exits,
        AVG(headcount_day) AS avg_daily_headcount
    FROM daily_counts
    GROUP BY DATE_TRUNC('month', report_date)::date
)
SELECT
    m.report_month,
    m.days_in_period,
    s.headcount_day - s.hires AS headcount_start,
    m.hires,
    m.voluntary_exits,
    m.exits,
    e.headcount_day - e.exits AS headcount_end,
    ROUND(m.avg_daily_headcount, 2) AS avg_daily_headcount,
    ROUND(m.voluntary_exits * 100.0 / NULLIF(m.avg_daily_headcount, 0), 2) AS voluntary_turnover_pct,
    ROUND(m.exits * 100.0 / NULLIF(m.avg_daily_headcount, 0), 2) AS overall_turnover_pct,
    (e.headcount_day - e.exits)
        - (s.headcount_day - s.hires + m.hires - m.exits) AS balance_difference
FROM monthly_summary m
JOIN daily_counts s ON s.report_date = m.first_day
JOIN daily_counts e ON e.report_date = m.last_day
ORDER BY m.report_month;
