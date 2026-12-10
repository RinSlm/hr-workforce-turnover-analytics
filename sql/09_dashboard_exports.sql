-- Подготовка трёх CSV для DataLens и Power BI. Выполняйте запросы по очереди.
-- Экспортируйте весь результат каждого запроса, включая заголовки.
-- Во всех запросах выбран период отчёта 2023–2025, срез — 2025-12-31.

-- 1. workforce_daily.csv
-- Строка: календарный день × департамент × профессия × уровень.
-- Источник KPI, месячной динамики и сравнения кадровых групп.
-- Нулевые дни сохранены для каждой группы.
-- Средняя численность: SUM(hc_day) / COUNTD(report_date).
-- Основной KPI: SUM(voluntary_exits) / средняя численность. Общий KPI: SUM(exits) / средняя численность.
-- При диапазоне длиннее 12 месяцев показывайте годовые значения, без единого процента.
-- Aon 9.9% применим только как справочный ориентир добровольной текучести за полные 12 месяцев.
-- Численность и стаж на конец периода берутся только за последнюю выбранную дату.
-- Контроль: 151248 строк, 2090 приёмов и 1060 увольнений.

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
)
SELECT
    d.report_date,
    e.department,
    e.job_family,
    e.job_level,
    e.job_level_name,
    COUNT(*) FILTER (
        WHERE e.hire_date < d.report_date
          AND (e.termination_date IS NULL OR e.termination_date >= d.report_date)
    ) AS hc_open,
    COUNT(*) FILTER (
        WHERE e.hire_date <= d.report_date
          AND (e.termination_date IS NULL OR e.termination_date >= d.report_date)
    ) AS hc_day,
    COUNT(*) FILTER (
        WHERE e.hire_date <= d.report_date
          AND (e.termination_date IS NULL OR e.termination_date > d.report_date)
    ) AS hc_close,
    COUNT(*) FILTER (
        WHERE e.hire_date = d.report_date
    ) AS hires,
    COUNT(*) FILTER (
        WHERE e.termination_date = d.report_date
    ) AS exits,
    COUNT(*) FILTER (
        WHERE e.termination_date = d.report_date
          AND e.termination_type = 'Voluntary'
    ) AS voluntary_exits,
    COUNT(*) FILTER (
        WHERE e.termination_date = d.report_date
          AND e.termination_type = 'Involuntary'
    ) AS involuntary_exits,
    SUM(CASE
        WHEN e.hire_date <= d.report_date
         AND (e.termination_date IS NULL OR e.termination_date > d.report_date)
        THEN d.report_date - e.hire_date
        ELSE 0
    END) AS tenure_close_days_sum,
    SUM(CASE
        WHEN e.termination_date = d.report_date
        THEN e.termination_date - e.hire_date
        ELSE 0
    END) AS exit_tenure_days_sum
FROM days d
CROSS JOIN public.employees e
GROUP BY d.report_date, e.department, e.job_family, e.job_level, e.job_level_name
ORDER BY d.report_date, e.department, e.job_family, e.job_level;


-- 2. employee_exits.csv
-- Строка: один уволившийся сотрудник; ключ — employee_id.
-- Источник типов и причин увольнений, распределения стажа.
-- Фильтр периода применяется к termination_date.
-- Контроль: 1060 строк с уникальным employee_id.

WITH period AS (
    SELECT
        DATE '2023-01-01' AS start_date,
        DATE '2025-12-31' AS end_date
),
exit_details AS (
    SELECT
        employee_id,
        hire_date,
        termination_date,
        department,
        job_family,
        job_level,
        job_level_name,
        termination_type,
        termination_reason,
        termination_date - hire_date AS tenure_at_exit_days,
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
)
SELECT
    employee_id,
    hire_date,
    termination_date,
    department,
    job_family,
    job_level,
    job_level_name,
    termination_type,
    termination_reason,
    tenure_at_exit_days,
    tenure_band_order,
    CASE tenure_band_order
        WHEN 1 THEN 'До 1 месяца'
        WHEN 2 THEN 'От 1 до 3 месяцев'
        WHEN 3 THEN 'От 3 до 12 месяцев'
        WHEN 4 THEN 'От 1 года до 3 лет'
        WHEN 5 THEN '3 года и более'
    END AS tenure_band
FROM exit_details
ORDER BY termination_date, employee_id;


-- 3. hire_cohorts.csv
-- Строка: один нанятый сотрудник; ключ — employee_id.
-- Фильтр периода выбирает даты приёма, наблюдение остаётся до observation_end.
-- early_exit = NULL при неполном наблюдении; не заменяйте этот NULL на 0.
-- Доля ранних уходов: SUM(early_exit) / SUM(eligible_hire) * 100.
-- При SUM(eligible_hire) = 0 доля не определена, в DataLens показываем пустое значение.
-- Контроль: 2090 строк, SUM(eligible_hire) = 1924, SUM(early_exit) = 184.

WITH period AS (
    SELECT
        DATE '2023-01-01' AS cohort_start,
        DATE '2025-12-31' AS cohort_end,
        DATE '2025-12-31' AS observation_end
),
hire_cohort AS (
    SELECT
        employee_id,
        hire_date,
        termination_date,
        department,
        job_family,
        job_level,
        job_level_name,
        observation_end,
        (hire_date + INTERVAL '3 months')::date AS three_month_date
    FROM public.employees
    CROSS JOIN period
    WHERE hire_date BETWEEN cohort_start AND cohort_end
)
SELECT
    employee_id,
    hire_date,
    department,
    job_family,
    job_level,
    job_level_name,
    observation_end,
    three_month_date,
    CASE
        WHEN three_month_date <= observation_end THEN 1
        ELSE 0
    END AS eligible_hire,
    CASE
        WHEN three_month_date > observation_end THEN NULL
        WHEN termination_date < three_month_date THEN 1
        ELSE 0
    END AS early_exit
FROM hire_cohort
ORDER BY hire_date, employee_id;
