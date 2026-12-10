-- Текучесть департаментов по отдельным календарным годам.
-- Основной показатель — добровольная текучесть; общая приведена отдельно.
-- Нулевые дни сохранены; знаменатель — средняя дневная численность департамента.
-- При неполном годе используйте фактические period_start и period_end.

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
        e.department,
        COUNT(*) FILTER (
            WHERE e.hire_date <= d.report_date
              AND (e.termination_date IS NULL OR e.termination_date >= d.report_date)
        ) AS headcount,
        COUNT(*) FILTER (
            WHERE e.termination_date = d.report_date
        ) AS exits,
        COUNT(*) FILTER (
            WHERE e.termination_date = d.report_date
              AND e.termination_type = 'Voluntary'
        ) AS voluntary_exits
    FROM days d
    CROSS JOIN public.employees e
    GROUP BY d.report_date, e.department
)
SELECT
    EXTRACT(YEAR FROM report_date)::int AS report_year,
    MIN(report_date) AS period_start,
    MAX(report_date) AS period_end,
    department,
    ROUND(AVG(headcount), 2) AS avg_daily_headcount,
    SUM(voluntary_exits) AS voluntary_exits,
    SUM(exits) AS exits,
    ROUND(SUM(voluntary_exits) * 100.0 / NULLIF(AVG(headcount), 0), 2)
        AS voluntary_turnover_pct,
    ROUND(SUM(exits) * 100.0 / NULLIF(AVG(headcount), 0), 2)
        AS overall_turnover_pct
FROM daily_counts
GROUP BY EXTRACT(YEAR FROM report_date), department
ORDER BY report_year, voluntary_turnover_pct DESC NULLS LAST, department;
