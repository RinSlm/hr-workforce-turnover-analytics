-- Выполняем после импорта data/processed/employees_clean.csv в public.employees.
-- В CSV пропуски записаны пустыми полями. Некоторые настройки импорта DBeaver
-- сохраняют их как пустые строки в текстовых столбцах.
-- Исправляем только два поля увольнения; остальные значения не меняем.

BEGIN;

UPDATE public.employees
SET termination_reason = NULLIF(termination_reason, ''),
    termination_type = NULLIF(termination_type, '')
WHERE termination_reason = ''
   OR termination_type = '';

COMMIT;


-- 1. Контроль загрузки.
-- Ожидаем 5000 строк и уникальных ID, по 3225 пропусков в полях увольнения,
-- 1512 пропусков manager_id. Остальные счётчики ошибок должны быть равны 0.

SELECT
    COUNT(*) AS row_count,
    COUNT(DISTINCT employee_id) AS unique_employees,
    COUNT(*) - COUNT(employee_id) AS missing_employee_id,
    COUNT(employee_id) - COUNT(DISTINCT employee_id) AS duplicate_employee_id,
    COUNT(*) - COUNT(termination_date) AS missing_termination_date,
    COUNT(*) - COUNT(termination_reason) AS missing_termination_reason,
    COUNT(*) - COUNT(termination_type) AS missing_termination_type,
    COUNT(*) - COUNT(manager_id) AS missing_manager_id,
    COUNT(*) FILTER (WHERE termination_reason = '') AS blank_termination_reason,
    COUNT(*) FILTER (WHERE termination_type = '') AS blank_termination_type,
    COUNT(*) FILTER (
        WHERE (termination_date IS NULL
               AND (termination_reason IS NOT NULL OR termination_type IS NOT NULL))
           OR (termination_date IS NOT NULL
               AND (termination_reason IS NULL OR termination_type IS NULL))
    ) AS inconsistent_exit_fields,
    COUNT(*) FILTER (
        WHERE hire_date > as_of_date
           OR termination_date < hire_date
           OR termination_date > as_of_date
    ) AS invalid_dates,
    COUNT(*) FILTER (
        WHERE as_of_date IS DISTINCT FROM DATE '2025-12-31'
    ) AS unexpected_as_of_date,
    COUNT(*) FILTER (
        WHERE is_active IS DISTINCT FROM (
            hire_date <= as_of_date
            AND (termination_date IS NULL OR termination_date > as_of_date)
        )
    ) AS inconsistent_active_status,
    COUNT(*) FILTER (
        WHERE termination_type IS DISTINCT FROM CASE
            WHEN termination_reason LIKE 'Voluntary - %' THEN 'Voluntary'
            WHEN termination_reason LIKE 'Involuntary - %' THEN 'Involuntary'
            WHEN termination_reason = 'Retirement' THEN 'Retirement'
            ELSE NULL
        END
    ) AS inconsistent_exit_type
FROM public.employees;


-- 2. Проверяем названия уровней и нормализованные должности.
-- Ожидаем Junior, Middle, Senior, Lead, Manager, Director;
-- количество сотрудников: 1511, 1223, 1090, 643, 355, 178.
-- Оба счётчика несоответствий должны быть равны 0.

SELECT
    job_level,
    job_level_name,
    COUNT(*) AS employee_count,
    COUNT(*) FILTER (
        WHERE job_level_name IS DISTINCT FROM CASE job_level
            WHEN 1 THEN 'Junior'
            WHEN 2 THEN 'Middle'
            WHEN 3 THEN 'Senior'
            WHEN 4 THEN 'Lead'
            WHEN 5 THEN 'Manager'
            WHEN 6 THEN 'Director'
        END
    ) AS inconsistent_level_name,
    COUNT(*) FILTER (
        WHERE job_level IN (1, 2)
          AND job_title IS DISTINCT FROM job_family || ' ' || job_level_name
    ) AS inconsistent_normalized_title
FROM public.employees
GROUP BY job_level, job_level_name
ORDER BY job_level;
