-- Доля сотрудников, уволившихся до трёх календарных месяцев работы.
-- Когорта определяется датами приёма.
-- В числитель и знаменатель входят только сотрудники с полным наблюдением.

WITH period AS (
    SELECT
        DATE '2023-01-01' AS cohort_start,
        DATE '2025-12-31' AS cohort_end,
        DATE '2025-12-31' AS observation_end
),
hire_cohort AS (
    SELECT
        hire_date,
        termination_date,
        hire_date + INTERVAL '3 months' AS three_month_date,
        observation_end
    FROM public.employees
    CROSS JOIN period
    WHERE hire_date BETWEEN cohort_start AND cohort_end
),
cohort_counts AS (
    SELECT
        COUNT(*) AS hires,
        COUNT(*) FILTER (
            WHERE three_month_date <= observation_end
        ) AS eligible_hires,
        COUNT(*) FILTER (
            WHERE three_month_date > observation_end
        ) AS incomplete_hires,
        COUNT(*) FILTER (
            WHERE three_month_date <= observation_end
              AND termination_date < three_month_date
        ) AS early_exits
    FROM hire_cohort
)
SELECT
    hires,
    eligible_hires,
    incomplete_hires,
    early_exits,
    ROUND(early_exits * 100.0 / NULLIF(eligible_hires, 0), 2) AS early_exit_pct
FROM cohort_counts;
