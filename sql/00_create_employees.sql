-- Run once in an empty hr_analytics database, before importing employees_clean.csv.
CREATE TABLE public.employees (
    employee_id INTEGER PRIMARY KEY,
    first_name TEXT,
    last_name TEXT,
    email TEXT,
    gender TEXT,
    birth_date DATE,
    hire_date DATE NOT NULL,
    termination_date DATE,
    termination_reason TEXT,
    department TEXT NOT NULL,
    job_title TEXT NOT NULL,
    job_level SMALLINT NOT NULL,
    manager_id INTEGER,
    location TEXT,
    employment_type TEXT,
    base_annual_salary NUMERIC(12, 2),
    is_active BOOLEAN NOT NULL,
    job_family TEXT NOT NULL,
    job_level_name TEXT NOT NULL,
    termination_type TEXT,
    as_of_date DATE NOT NULL
);
