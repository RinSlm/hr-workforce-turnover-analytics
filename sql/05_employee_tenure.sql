-- 1. Средний стаж двух разных групп сотрудников.
-- У действующих: на конец последнего дня периода.
-- У уволившихся за период: на дату увольнения.

WITH period AS (
    SELECT
        DATE '2023-01-01' AS start_date,
        DATE '2025-12-31' AS end_date
)
SELECT
    'Active at period end' AS employee_group,
    COUNT(*) AS employee_count,
    ROUND(AVG(end_date - hire_date) / 365.25, 2) AS avg_tenure_years
FROM public.employees
CROSS JOIN period
WHERE hire_date <= end_date
  AND (termination_date IS NULL OR termination_date > end_date)
UNION ALL
SELECT
    'Exited in period' AS employee_group,
    COUNT(*) AS employee_count,
    ROUND(AVG(termination_date - hire_date) / 365.25, 2) AS avg_tenure_years
FROM public.employees
CROSS JOIN period
WHERE termination_date BETWEEN start_date AND end_date;


-- 2. Распределение увольнений по стажу: доли среди увольнений периода.
-- Границы заданы календарными месяцами, а не фиксированными 30/90 днями.
-- Верхняя граница первых четырёх групп не включается.
-- При изменении периода задайте одинаковые даты в обоих запросах.

WITH period AS (
    SELECT
        DATE '2023-01-01' AS start_date,
        DATE '2025-12-31' AS end_date
),
exit_tenure AS (
    SELECT
        CASE
            WHEN termination_date < hire_date + INTERVAL '1 month' THEN 1
            WHEN termination_date < hire_date + INTERVAL '3 months' THEN 2
            WHEN termination_date < hire_date + INTERVAL '12 months' THEN 3
            WHEN termination_date < hire_date + INTERVAL '36 months' THEN 4
            ELSE 5
        END AS tenure_band_order
    FROM public.employees
    CROSS JOIN period
    WHERE termination_date BETWEEN start_date AND end_date
),
band_counts AS (
    SELECT
        tenure_band_order,
        COUNT(*) AS exits
    FROM exit_tenure
    GROUP BY tenure_band_order
)
SELECT
    tenure_band_order,
    CASE tenure_band_order
        WHEN 1 THEN 'До 1 месяца'
        WHEN 2 THEN 'От 1 до 3 месяцев'
        WHEN 3 THEN 'От 3 до 12 месяцев'
        WHEN 4 THEN 'От 1 года до 3 лет'
        WHEN 5 THEN '3 года и более'
    END AS tenure_band,
    exits,
    ROUND(exits * 100.0 / SUM(exits) OVER (), 2) AS share_of_exits_pct
FROM band_counts
ORDER BY tenure_band_order;
