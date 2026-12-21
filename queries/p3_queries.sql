-- PROJECT 3: HOSPITAL OPERATIONS & HEALTHCARE PERFORMANCE
-- File: p3_queries.sql
-- Purpose: Database validation, de-identified view creation, and management queries
-- Data Period: January 2011 to February 2022
-- ============================================================================

-- ============================================================================
-- TASK 1: CREATE DATABASE & ALL FIVE TABLES (PRIMARY & FOREIGN KEYS) 
-- ============================================================================

DROP DATABASE IF EXISTS hospital_db;
CREATE DATABASE hospital_db;
USE hospital_db;

DROP TABLE IF EXISTS procedures;
DROP TABLE IF EXISTS encounters;
DROP TABLE IF EXISTS patients;
DROP TABLE IF EXISTS organizations;
DROP TABLE IF EXISTS payers;

-- 1. Payers Table (Insurance providers)
CREATE TABLE payers (
  payer_id CHAR(36) PRIMARY KEY,
  name     VARCHAR(255)
);

-- 2. Organizations Table (Hospital metadata)
CREATE TABLE organizations (
  organization_id CHAR(36) PRIMARY KEY,
  name            VARCHAR(255)
);

-- 3. Patients Table (Demographics & personal attributes) 
CREATE TABLE patients (
  patient_id CHAR(36) PRIMARY KEY,
  birthdate  DATE,
  deathdate  DATE NULL,
  marital    VARCHAR(10),
  gender     VARCHAR(10)
);

-- 4. Encounters Table (Core transactional visits & costs)
CREATE TABLE encounters (
  encounter_id        CHAR(36) PRIMARY KEY,
  start_ts            DATETIME,
  stop_ts             DATETIME,
  patient_id          CHAR(36),
  organization_id     CHAR(36),
  payer_id            CHAR(36),
  encounter_class     VARCHAR(40),
  code                VARCHAR(40),
  description         VARCHAR(255),
  base_encounter_cost DECIMAL(12,2),
  total_claim_cost    DECIMAL(12,2),
  payer_coverage      DECIMAL(12,2),
  reason_code         VARCHAR(40) NULL,
  reason_description  VARCHAR(255) NULL,
  FOREIGN KEY (patient_id)      REFERENCES patients(patient_id),
  FOREIGN KEY (organization_id) REFERENCES organizations(organization_id),
  FOREIGN KEY (payer_id)        REFERENCES payers(payer_id)
);

-- 5. Procedures Table (Line-item medical & surgical procedures)
CREATE TABLE procedures (
  procedure_id       INT AUTO_INCREMENT PRIMARY KEY,
  start_ts           DATETIME,
  stop_ts            DATETIME NULL,
  patient_id         CHAR(36),
  encounter_id       CHAR(36),
  code               VARCHAR(40),
  description        VARCHAR(255),
  base_cost          DECIMAL(12,2),
  reason_code        VARCHAR(40) NULL,
  reason_description VARCHAR(255) NULL,
  FOREIGN KEY (patient_id)   REFERENCES patients(patient_id),
  FOREIGN KEY (encounter_id) REFERENCES encounters(encounter_id)
);

SHOW TABLES;

-- ============================================================================
-- TASK 1B: FIRST CONVERSION OF THE T/Z TIMESTAMPS (INSERT BLOCKS)
-- ============================================================================

INSERT INTO payers (payer_id, name)
SELECT TRIM(Id), TRIM(NAME) FROM stg_payers;

INSERT INTO organizations (organization_id, name)
SELECT TRIM(Id), TRIM(NAME) FROM stg_organizations;

INSERT INTO patients (patient_id, birthdate, deathdate, marital, gender)
SELECT TRIM(Id),
       STR_TO_DATE(BIRTHDATE, '%Y-%m-%d'),
       STR_TO_DATE(NULLIF(TRIM(DEATHDATE), ''), '%Y-%m-%d'),
       NULLIF(TRIM(MARITAL), ''),
       NULLIF(TRIM(GENDER), '')
FROM stg_patients;

SELECT 'payers' AS tbl, COUNT(*) AS n FROM payers
UNION ALL SELECT 'organizations', COUNT(*) FROM organizations
UNION ALL SELECT 'patients', COUNT(*) FROM patients
UNION ALL SELECT 'patients with death date', COUNT(deathdate) FROM patients;

-- ============================================================================
-- TASK 1C: SECOND CONVERSION AND INSERTING BLOCK
-- ============================================================================

INSERT INTO encounters (
  encounter_id, start_ts, stop_ts, patient_id, organization_id, payer_id,
  encounter_class, code, description, base_encounter_cost, total_claim_cost,
  payer_coverage, reason_code, reason_description
)
SELECT TRIM(Id),
       STR_TO_DATE(START, '%Y-%m-%dT%H:%i:%sZ'),
       STR_TO_DATE(STOP,  '%Y-%m-%dT%H:%i:%sZ'),
       TRIM(PATIENT),
       TRIM(ORGANIZATION),
       TRIM(PAYER),
       TRIM(ENCOUNTERCLASS),
       TRIM(CODE),
       TRIM(DESCRIPTION),
       CAST(NULLIF(TRIM(BASE_ENCOUNTER_COST), '') AS DECIMAL(12,2)),
       CAST(NULLIF(TRIM(TOTAL_CLAIM_COST), '')    AS DECIMAL(12,2)),
       CAST(NULLIF(TRIM(PAYER_COVERAGE), '')      AS DECIMAL(12,2)),
       NULLIF(TRIM(REASONCODE), ''),
       NULLIF(TRIM(REASONDESCRIPTION), '')
FROM stg_encounters;

SELECT COUNT(*)                     AS n_rows,
       SUM(start_ts IS NULL)        AS null_start,
       SUM(stop_ts IS NULL)         AS null_stop,
       MIN(start_ts)                AS earliest,
       MAX(start_ts)                AS latest,
       ROUND(SUM(total_claim_cost)) AS total_cost
FROM encounters;

-- ============================================================================
-- TASK 1D: THIRD CONVERSION AND INSERTING BLOCK
-- ============================================================================

INSERT INTO procedures (
  start_ts, stop_ts, patient_id, encounter_id, code, description,
  base_cost, reason_code, reason_description
)
SELECT STR_TO_DATE(NULLIF(TRIM(START), ''), '%Y-%m-%dT%H:%i:%sZ'),
       STR_TO_DATE(NULLIF(TRIM(STOP),  ''), '%Y-%m-%dT%H:%i:%sZ'),
       TRIM(PATIENT),
       TRIM(ENCOUNTER),
       TRIM(CODE),
       TRIM(DESCRIPTION),
       CAST(NULLIF(TRIM(BASE_COST), '') AS DECIMAL(12,2)),
       NULLIF(TRIM(REASONCODE), ''),
       NULLIF(TRIM(REASONDESCRIPTION), '')
FROM stg_procedures;

SELECT COUNT(*)                AS n_rows,
       SUM(start_ts IS NULL)   AS null_start,
       SUM(stop_ts IS NULL)    AS null_stop,
       MIN(start_ts)           AS earliest,
       MAX(start_ts)           AS latest,
       COUNT(DISTINCT encounter_id) AS encounters_with_procedures
FROM procedures;

-- ============================================================================
-- TASK 2: DATA QUALITY CHECKS (KEYS, DATES, AND COST VALUES)
-- ============================================================================

-- Task 2a. Check for duplicate primary keys in patients and encounters
SELECT 'stg_patients' AS tbl,
       COUNT(*) AS total_rows,
       COUNT(DISTINCT Id) AS distinct_ids,
       COUNT(*) - COUNT(DISTINCT Id) AS duplicate_ids,
       SUM(Id IS NULL OR TRIM(Id) = '') AS blank_ids
FROM stg_patients
UNION ALL
SELECT 'stg_encounters', COUNT(*), COUNT(DISTINCT Id),
       COUNT(*) - COUNT(DISTINCT Id),
       SUM(Id IS NULL OR TRIM(Id) = '')
FROM stg_encounters
UNION ALL
SELECT 'patients', COUNT(*), COUNT(DISTINCT patient_id),
       COUNT(*) - COUNT(DISTINCT patient_id), 0
FROM patients
UNION ALL
SELECT 'encounters', COUNT(*), COUNT(DISTINCT encounter_id),
       COUNT(*) - COUNT(DISTINCT encounter_id), 0
FROM encounters;
-- Result: patients 974 rows / 974 distinct ids; encounters 27,891 rows / 27,891 distinct ids; no duplicates, no blank ids.
-- Decision: none needed.

-- Task 2b. Check for orphan foreign keys in encounters (missing Patient or Payer match)
SELECT 'encounters with no matching patient' AS check_name,
       COUNT(*) AS n
FROM stg_encounters e
LEFT JOIN stg_patients p ON TRIM(e.PATIENT) = TRIM(p.Id)
WHERE p.Id IS NULL
UNION ALL
SELECT 'encounters with no matching payer', COUNT(*)
FROM stg_encounters e
LEFT JOIN stg_payers y ON TRIM(e.PAYER) = TRIM(y.Id)
WHERE y.Id IS NULL
UNION ALL
SELECT 'encounters with no matching organization', COUNT(*)
FROM stg_encounters e
LEFT JOIN stg_organizations o ON TRIM(e.ORGANIZATION) = TRIM(o.Id)
WHERE o.Id IS NULL
UNION ALL
SELECT 'encounters with a blank patient, payer or organization', COUNT(*)
FROM stg_encounters
WHERE NULLIF(TRIM(PATIENT), '') IS NULL
   OR NULLIF(TRIM(PAYER), '') IS NULL
   OR NULLIF(TRIM(ORGANIZATION), '') IS NULL;
-- Result: 0 encounters without a matching patient, payer or organization; 0 blank keys.
-- Decision: none needed. The foreign keys on the typed table enforce this from now on.

-- Task 2c. Check encounter date range and invalid timestamps (Stop before Start)
SELECT 'earliest start'                 AS check_name, CAST(MIN(start_ts) AS CHAR) AS result FROM encounters
UNION ALL
SELECT 'latest start',                   CAST(MAX(start_ts) AS CHAR) FROM encounters
UNION ALL
SELECT 'latest stop',                    CAST(MAX(stop_ts)  AS CHAR) FROM encounters
UNION ALL
SELECT 'stop before start',              CAST(COUNT(*) AS CHAR)
FROM encounters WHERE stop_ts < start_ts
UNION ALL
SELECT 'longer than 24 hours',           CAST(COUNT(*) AS CHAR)
FROM encounters WHERE TIMESTAMPDIFF(HOUR, start_ts, stop_ts) > 24
UNION ALL
SELECT 'longer than 30 days',            CAST(COUNT(*) AS CHAR)
FROM encounters WHERE TIMESTAMPDIFF(DAY, start_ts, stop_ts) > 30;
-- Result: starts run 2011-01-02 to 2022-02-05; N encounters stop before they start; N longer than 24 hours; N longer than 30 days.
-- Decision: keep all rows. Report duration with and without the very long encounters if it is used.

-- Task 2d. Check cost anomalies (nulls, negative values, or coverage exceeding claim cost)
SELECT
  SUM(TIMESTAMPDIFF(SECOND, start_ts, stop_ts) > 86400)                              AS over_24h,
  SUM(start_ts IS NULL OR stop_ts IS NULL OR patient_id IS NULL
      OR payer_id IS NULL OR encounter_class IS NULL)                                 AS null_keys,
  SUM(base_encounter_cost IS NULL OR total_claim_cost IS NULL
      OR payer_coverage IS NULL)                                                      AS null_costs,
  SUM(base_encounter_cost < 0 OR total_claim_cost < 0 OR payer_coverage < 0)          AS negative_values,
  SUM(payer_coverage > total_claim_cost)                                              AS coverage_over_cost,
  SUM(total_claim_cost < base_encounter_cost)                                         AS cost_below_base,
  SUM(total_claim_cost = 0)                                                           AS zero_cost
FROM encounters;
-- Result: N null keys; N null costs; N negative values; N coverage above total cost; 89 with total cost below base cost (all zero total cost).
-- Decision: keep the zero-cost encounters and treat them as their own group in cost averages.

-- Task 2e. procedures and related flags
SELECT
  (SELECT COUNT(*) FROM procedures p
     JOIN encounters e ON p.encounter_id = e.encounter_id
     WHERE p.start_ts > e.stop_ts)                           AS proc_after_stop,
  (SELECT COUNT(*) FROM encounters e
     JOIN patients p ON e.patient_id = p.patient_id
     WHERE e.start_ts > p.deathdate + INTERVAL 1 DAY)        AS after_death,
  (SELECT COUNT(*) FROM encounters
     WHERE start_ts >= '2022-02-01')                         AS feb_2022,
  (SELECT COUNT(*) FROM encounters e
     LEFT JOIN procedures p ON e.encounter_id = p.encounter_id) AS join_rows,
  (SELECT ROUND(SUM(e.total_claim_cost)) FROM encounters e
     LEFT JOIN procedures p ON e.encounter_id = p.encounter_id) AS join_cost;
-- 22,328 procedure lines start after their encounter ended -> use the encounter start date for all time buckets.
-- 53 encounters are more than a day after a recorded death -> keep, but leave out of patient-lifetime numbers.
-- Feb 2022 has 1 encounter -> leave it out of monthly trends (last full month is Jan 2022).
-- Joining encounters to procedures gives 60,922 rows and 3.9x the cost -> sum procedures per encounter first.

-- ============================================================================
-- TASK 3: BUILD VIEW V_ENCOUNTER_FAST
-- ============================================================================
-- One row per encounter, with class, payer, dates and cost fields, and no personal identifiers.

CREATE OR REPLACE VIEW v_encounter_fact AS
SELECT e.encounter_id,
       e.patient_id,
       e.start_ts,
       e.stop_ts,
       DATE(e.start_ts)                          AS encounter_date,
       DATE_FORMAT(e.start_ts, '%Y-%m')          AS encounter_month,
       YEAR(e.start_ts)                          AS encounter_year,
       e.encounter_class,
       y.name                                    AS payer_name,
       e.base_encounter_cost,
       e.total_claim_cost,
       e.payer_coverage,
       e.total_claim_cost = 0                    AS is_zero_cost,
       COALESCE(pc.procedure_count, 0)           AS procedure_count
FROM encounters e
JOIN payers y ON e.payer_id = y.payer_id
LEFT JOIN (SELECT encounter_id, COUNT(*) AS procedure_count
           FROM procedures
           GROUP BY encounter_id) pc ON e.encounter_id = pc.encounter_id;

SELECT COUNT(*)                      AS n_rows,
       COUNT(DISTINCT encounter_id)  AS distinct_encounters,
       ROUND(SUM(total_claim_cost))  AS total_cost,
       SUM(procedure_count)          AS procedure_lines
FROM v_encounter_fact;

-- ============================================================================
-- TASK 4 (QUESTION 1): ACTIVITY TREND & YEAR-ON-YEAR CHANGE
-- Management Question: How many encounters and patients are there each month 
-- and year, and how has that changed?
-- ============================================================================

-- 4a. Yearly encounters, distinct patients, and Year-on-Year (YoY) % change using LAG()

WITH yearly AS (
  SELECT encounter_year,
         COUNT(*)                   AS encounters,
         COUNT(DISTINCT patient_id) AS patients
  FROM v_encounter_fact
  GROUP BY encounter_year
)
SELECT encounter_year,
       encounters,
       ROUND(100 * (encounters - LAG(encounters) OVER (ORDER BY encounter_year))
                 / LAG(encounters) OVER (ORDER BY encounter_year), 1) AS encounters_yoy_pct,
       patients,
       ROUND(100 * (patients - LAG(patients) OVER (ORDER BY encounter_year))
                 / LAG(patients) OVER (ORDER BY encounter_year), 1)   AS patients_yoy_pct
FROM yearly
ORDER BY encounter_year;
-- Answers question 1 (activity trend).
-- 2022 holds January only (Feb 2022 has 1 encounter), so its year-on-year change is not a real decline and is left out of the trend.
-- Distinct patients per year cannot be summed across years.

-- 4b. Monthly encounters and distinct patients (used for Python seasonality & forecasting)
SELECT encounter_month,
       COUNT(*)                   AS encounters,
       COUNT(DISTINCT patient_id) AS patients,
       CASE WHEN encounter_month = '2022-02' THEN 'partial' ELSE 'full' END AS month_status
FROM v_encounter_fact
GROUP BY encounter_month
ORDER BY encounter_month;
-- Answers question 1. Feb 2022 is flagged partial and is left out of the outlook; Jan 2011 is low (86) and is read with care.

-- ============================================================================
-- TASK 5 (QUESTIONS 2, 3, & 4): SERVICE MIX, COST DRIVERS & PAYER COVERAGE
-- Management Questions:
--   Q2: Which encounter types account for the most activity, and has mix shifted?
--   Q3: How do total and average cost move over time, and which classes drive cost?
--   Q4: Who pays for care, and how do cost and coverage differ by payer?
-- ============================================================================

-- 5a. Overall encounter mix by class & duration split (>24h vs <=24h)
SELECT encounter_class,
       COUNT(*) AS encounters,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_all
FROM v_encounter_fact
GROUP BY encounter_class
ORDER BY encounters DESC;

-- 5b. class share of encounters by year, 2011-2021. Answers question 2 (has the mix shifted).
SELECT encounter_year,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(encounter_class = 'ambulatory'), 1) AS ambulatory_pct,
       ROUND(100 * AVG(encounter_class = 'outpatient'), 1) AS outpatient_pct,
       ROUND(100 * AVG(encounter_class = 'urgentcare'), 1) AS urgentcare_pct,
       ROUND(100 * AVG(encounter_class = 'emergency'), 1)  AS emergency_pct,
       ROUND(100 * AVG(encounter_class = 'wellness'), 1)   AS wellness_pct,
       ROUND(100 * AVG(encounter_class = 'inpatient'), 1)  AS inpatient_pct
FROM v_encounter_fact
WHERE encounter_year < 2022
GROUP BY encounter_year
ORDER BY encounter_year;
-- 2022 left out: January only.

-- 5c: who pays, average claim cost, coverage % and zero-coverage count by payer. Answers question 4.
-- Coverage % = total payer coverage / total claim cost for that payer.
-- Flag: several private payers show about 0% coverage, which looks like a quirk of the data and is not read as a business finding.

SELECT payer_name,
       COUNT(*)                                                   AS encounters,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)           AS pct_of_encounters,
       ROUND(SUM(total_claim_cost))                               AS total_cost,
       ROUND(AVG(total_claim_cost), 2)                            AS avg_claim_cost,
       ROUND(100 * SUM(payer_coverage) / SUM(total_claim_cost), 1) AS coverage_pct,
       SUM(payer_coverage = 0)                                    AS zero_coverage_encounters
FROM v_encounter_fact
GROUP BY payer_name
ORDER BY encounters DESC;
-- Coverage % = total payer coverage / total claim cost for that payer.
-- Flag: several private payers show about 0% coverage, which looks like a quirk of the data and is not read as a business finding.

-- Task 5d: total and average claim cost by encounter class. Answers question 3 (which encounter types drive cost).
-- Averages are pulled up by a small number of very expensive encounters (median 279 vs mean 3,640); the median is shown in Python.
SELECT encounter_class,
       COUNT(*)                                                      AS encounters,
       ROUND(SUM(total_claim_cost))                                  AS total_cost,
       ROUND(100 * SUM(total_claim_cost)
             / SUM(SUM(total_claim_cost)) OVER (), 1)                AS pct_of_total_cost,
       ROUND(AVG(total_claim_cost), 2)                               AS avg_claim_cost,
       SUM(is_zero_cost)                                             AS zero_cost_encounters
FROM v_encounter_fact
GROUP BY encounter_class
ORDER BY total_cost DESC;

-- ============================================================================
-- TASK 6 (QUESTION 5): TOP 10 PROCEDURES BY VOLUME AND BY COST
-- Management Question: Which procedures are performed most often, and which cost the most?
-- ============================================================================

-- Task 6a: top 10 procedures by number performed. Answers question 5.
-- Counts procedure lines from the procedures table directly (no join to encounters, so no cost inflation).

SELECT code,
       description,
       COUNT(*)                                         AS times_performed,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_all_lines,
       ROUND(AVG(base_cost), 2)                         AS avg_base_cost
FROM procedures
GROUP BY code, description
ORDER BY times_performed DESC, code
LIMIT 10;

-- Task 6b: top 10 procedures by highest average base cost, with volume. Answers question 5.
-- Only procedures performed at least 10 times, so one-off rare procedures do not top the list.
-- Note: base_cost is the procedure's base cost, not the claim cost billed to the payer.
-- Note: depression screening appears under two codes with the same count (3,614); treat as one activity when reporting.
SELECT code,
       description,
       COUNT(*)                 AS times_performed,
       ROUND(AVG(base_cost), 2) AS avg_base_cost,
       ROUND(SUM(base_cost))    AS total_base_cost
FROM procedures
GROUP BY code, description
HAVING COUNT(*) >= 10
ORDER BY avg_base_cost DESC, code
LIMIT 10; 
-- Without the HAVING filter, a procedure performed once ranks in the top 10 (lung biospy, 23,141) snd ICU admission (5 lines) tops the list at 206,260; the filter keeps the list to recurring procedures.

-- ============================================================================
-- TASK:7 (QUESTION 6): RETURN VISIT WITHIN 30 DAYS
-- A return = an encounter starting 0-30 days after the same patient's previous encounter ended (LAG over patient, ordered by start). First encounters are not returns.
-- Counted under the class of the encounter the patient returned to. 'overlapping' = starts before the previous one ended; not counted as a return.
-- ============================================================================

WITH gaps AS (
  SELECT encounter_class,
         DATEDIFF(start_ts,
                  LAG(stop_ts) OVER (PARTITION BY patient_id
                                     ORDER BY start_ts, encounter_id)) AS days_since_prev
  FROM v_encounter_fact
)
SELECT encounter_class,
       COUNT(*)                                             AS encounters,
       SUM(days_since_prev BETWEEN 0 AND 30)                AS returns_30d,
       ROUND(100 * SUM(days_since_prev BETWEEN 0 AND 30)
             / COUNT(*), 1)                                 AS return_rate_pct,
       SUM(days_since_prev < 0)                             AS overlapping
FROM gaps
GROUP BY encounter_class
ORDER BY return_rate_pct DESC;


-- ==============================================================================
-- TASK 8: EXPORT THE VIEW AND THE RESULT TABLES
-- ==============================================================================
-- The view export is patient-level (one row per encounter, with a patient id).
-- It is saved to a private folder outside this repository and is not published.
-- SELECT * FROM hospital_db.v_encounter_fact;   -- exported as p3_encounter_fact.csv (private)

-- Result tables (aggregates only, safe to publish), one per query above:
-- p3_q1_activity_by_year.csv ............ Done
-- p3_q1_activity_by_month.csv ........... Done
-- p3_q2_mix_overall.csv ................. Done
-- p3_q2_mix_by_year.csv ................. Done
-- p3_q3_cost_by_class.csv ............... Done
-- p3_q4_payers.csv ...................... Done
-- p3_q5_top_procedures_by_volume.csv .... Done
-- p3_q5_top_procedures_by_cost.csv ...... Done
-- p3_q6_return_visits_by_class.csv ...... Done

SELECT COUNT(*)                   AS encounters,
       COUNT(DISTINCT patient_id) AS patients,
       SUM(total_claim_cost)      AS total_claim_cost
FROM encounters;

SELECT encounter_year,
       encounter_class,
       payer_name,
       COUNT(*)                        AS encounters,
       ROUND(SUM(total_claim_cost), 2) AS total_cost
FROM v_encounter_fact
GROUP BY encounter_year, encounter_class, payer_name
ORDER BY encounter_year, encounter_class, payer_name;
-- Excel source: encounters and total cost by year, class and payer (aggregates only, no patient ids).
-- p3_encounter_summary.csv ........... Done
