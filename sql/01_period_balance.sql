-- Баланс численности за выбранный период.
-- Начальная численность: до событий первого дня.
-- Конечная численность: после событий последнего дня.

WITH period AS (
    SELECT
        DATE '2024-01-15' AS start_date,
        DATE '2024-02-15' AS end_date
),
totals AS (
    SELECT
        COUNT(*) FILTER (
            WHERE hire_date < start_date
              AND (termination_date IS NULL OR termination_date >= start_date)
        ) AS headcount_start,
        COUNT(*) FILTER (
            WHERE hire_date BETWEEN start_date AND end_date
        ) AS hires,
        COUNT(*) FILTER (
            WHERE termination_date BETWEEN start_date AND end_date
        ) AS exits,
        COUNT(*) FILTER (
            WHERE hire_date <= end_date
              AND (termination_date IS NULL OR termination_date > end_date)
        ) AS headcount_end
    FROM public.employees
    CROSS JOIN period
)
SELECT
    headcount_start,
    hires,
    exits,
    headcount_end,
    headcount_end - (headcount_start + hires - exits) AS balance_difference
FROM totals;