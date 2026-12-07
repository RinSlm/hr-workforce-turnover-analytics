-- 1. Текучесть по профессиональным группам за 2023–2025 годы.
-- Департамент показывает принадлежность профессии.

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
        e.job_family,
        COUNT(*) FILTER (
            WHERE e.hire_date <= d.report_date
              AND (e.termination_date IS NULL OR e.termination_date >= d.report_date)
        ) AS headcount
    FROM days d
    CROSS JOIN public.employees e
    GROUP BY d.report_date, e.department, e.job_family
),
headcount_summary AS (
    SELECT
        department,
        job_family,
        AVG(headcount) AS avg_daily_headcount
    FROM daily_headcount
    GROUP BY department, job_family
),
group_exits AS (
    SELECT
        department,
        job_family,
        COUNT(*) FILTER (
            WHERE termination_date BETWEEN start_date AND end_date
        ) AS exits
    FROM public.employees
    CROSS JOIN period
    GROUP BY department, job_family
)
SELECT
    h.department,
    h.job_family,
    ROUND(h.avg_daily_headcount, 2) AS avg_daily_headcount,
    x.exits,
    ROUND(x.exits * 100.0 / NULLIF(h.avg_daily_headcount, 0), 2) AS turnover_pct
FROM headcount_summary h
JOIN group_exits x
    ON h.department = x.department
   AND h.job_family = x.job_family
ORDER BY turnover_pct DESC NULLS LAST, h.department, h.job_family;


-- 2. Текучесть по уровням, без дополнительного деления на профессии.
-- При изменении периода задайте одинаковые даты в обоих запросах.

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
        e.job_level,
        e.job_level_name,
        COUNT(*) FILTER (
            WHERE e.hire_date <= d.report_date
              AND (e.termination_date IS NULL OR e.termination_date >= d.report_date)
        ) AS headcount
    FROM days d
    CROSS JOIN public.employees e
    GROUP BY d.report_date, e.job_level, e.job_level_name
),
headcount_summary AS (
    SELECT
        job_level,
        job_level_name,
        AVG(headcount) AS avg_daily_headcount
    FROM daily_headcount
    GROUP BY job_level, job_level_name
),
group_exits AS (
    SELECT
        job_level,
        COUNT(*) FILTER (
            WHERE termination_date BETWEEN start_date AND end_date
        ) AS exits
    FROM public.employees
    CROSS JOIN period
    GROUP BY job_level
)
SELECT
    h.job_level,
    h.job_level_name,
    ROUND(h.avg_daily_headcount, 2) AS avg_daily_headcount,
    x.exits,
    ROUND(x.exits * 100.0 / NULLIF(h.avg_daily_headcount, 0), 2) AS turnover_pct
FROM headcount_summary h
JOIN group_exits x ON h.job_level = x.job_level
ORDER BY h.job_level;
