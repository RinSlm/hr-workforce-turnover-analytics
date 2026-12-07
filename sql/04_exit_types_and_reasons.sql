-- 1. Доли добровольных и недобровольных увольнений среди всех увольнений периода.

WITH period AS (
    SELECT
        DATE '2023-01-01' AS start_date,
        DATE '2025-12-31' AS end_date
),
type_counts AS (
    SELECT
        termination_type,
        COUNT(*) AS exits
    FROM public.employees
    CROSS JOIN period
    WHERE termination_date BETWEEN start_date AND end_date
    GROUP BY termination_type
)
SELECT
    termination_type,
    exits,
    ROUND(exits * 100.0 / SUM(exits) OVER (), 2) AS share_of_all_exits_pct
FROM type_counts
ORDER BY exits DESC, termination_type;


-- 2. Причины добровольных увольнений: доли внутри группы Voluntary.
-- При изменении периода задайте одинаковые даты в обоих запросах.

WITH period AS (
    SELECT
        DATE '2023-01-01' AS start_date,
        DATE '2025-12-31' AS end_date
),
reason_counts AS (
    SELECT
        termination_reason,
        COUNT(*) AS exits
    FROM public.employees
    CROSS JOIN period
    WHERE termination_date BETWEEN start_date AND end_date
      AND termination_type = 'Voluntary'
    GROUP BY termination_reason
)
SELECT
    termination_reason,
    exits,
    ROUND(exits * 100.0 / SUM(exits) OVER (), 2) AS share_of_voluntary_exits_pct
FROM reason_counts
ORDER BY exits DESC, termination_reason;
