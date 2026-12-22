# Hospital Operations & Healthcare Performance

A SQL, Python, Excel and Power BI analysis of hospital activity, cost, payers, procedures and repeat visits, January 2011 to February 2022, written up for a hospital management team.

![Dashboard](visuals/p3_dashboard.png)

### Key results

- **Cost is concentrated:** the top 10% of encounters carry 66.6% of total cost.
- **The uninsured drive cost:** 31.6% of encounters but about 48% of cost.
- **Urgent care stands out:** 23.0% of cost from 13.1% of encounters, with the highest 30-day return rate (75.2%).
- **The outlook is a floor:** the back-test under-predicted by about 36%, so plan for 1,786 encounters (high case), not 1,454.

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Objectives](#2-objectives)
3. [Project Scope & Tools](#3-project-scope--tools)
4. [Repository Structure](#4-repository-structure)
5. [Data Workflow](#5-data-workflow)
6. [Data Model & Schema](#6-data-model--schema)
7. [ERD - Entity Relationship Diagram](#7-erd---entity-relationship-diagram)
8. [Analysis & Metrics](#8-analysis--metrics)
9. [Key Insights](#9-key-insights)
10. [Recommendations](#10-recommendations)
11. [Assumptions & Limitations](#11-assumptions--limitations)
12. [Future Enhancements](#12-future-enhancements)
13. [Deliverables](#13-deliverables)
14. [Author](#14-author)

---

## 1. Project Overview

A hospital management team wants to understand how busy the hospital has been, what it costs, who pays, which procedures dominate and how often patients come back. This project answers those questions from one hospital organization's records: 27,891 encounters, 974 patients and 47,701 procedure lines.

The hospital is not named. The data covers a single organization, so every figure refers to "the hospital".

**Data privacy:** raw files and any patient-level extract are kept private and are not in this repository. Only aggregated results, charts and screenshots are published.

## 2. Objectives

The brief, written by the author with an AI assistant acting as the hospital executive, asks for seven answers and three recommendations that management could act on next quarter, each tied to a number.

1. **Activity trend:** how many encounters and patients each month and year, and how has that changed?
2. **Service mix:** which encounter types account for the most activity, and has the mix shifted?
3. **Cost:** how do total and average cost per encounter move over time, and which encounter types drive cost?
4. **Payers:** who pays for care, and how do cost and coverage differ by payer?
5. **Procedures:** which are performed most often, and which cost the most?
6. **Repeat visits:** how often do patients return within 30 days, and does it differ by encounter type?
7. **Outlook:** what activity should the hospital plan for over the next six months, and how reliable is that estimate?

## 3. Project Scope & Tools

| Tool | Used for |
|---|---|
| MySQL | Database build, typed tables with keys, reporting view, data-quality checks and eight analysis queries |
| Python (pandas, Jupyter) | Data profile, cost-spread analysis, seasonality check, six-month outlook with back-test |
| Excel | Control Totals sheet and two pivot tables |
| Power BI | One-page dashboard: five measures, year and class slicers |

**In scope:** January 2011 to February 2022, one hospital organization.
**Out of scope:** patient-level modelling, clinical outcomes, and any data not in the supplied tables.

## 4. Repository Structure

```
.
├── data/            # aggregate CSVs only (no raw data, no patient-level extract)
├── docs/            # p3_memo.pdf and supporting documentation
├── notebooks/       # p3_analysis.ipynb and HTML export
├── queries/         # p3_queries.sql
├── reports/            # p3_report.pdf, p3_analysis.xlsx
├── scripts/
├── visuals/         # charts and dashboard screenshots
├── .gitignore
├── project_metadata.yml
├── requirements.txt
└── README.md
```

Raw CSVs, the SQL database dump, the patient-level export and the Power BI file (`.pbix`) stay in a private folder outside this repository and are excluded in `.gitignore`.

## 5. Data Workflow

1. **Load:** raw CSVs loaded into MySQL staging tables (`stg_` text tables).
2. **Type:** staging tables converted to typed tables with primary and foreign keys.
3. **Model:** view `v_encounter_fact` built with one row per encounter, procedures counted per encounter.
4. **Check:** duplicate keys, orphan rows, date logic, zero-cost rows and the cost effect of joining procedures.
5. **Analyse:** eight SQL queries, five Python tasks and two Excel tasks.
6. **Reconcile:** control totals compared across SQL, Python and Excel.
7. **Report:** Power BI dashboard and one-page memo.

**Control totals (SQL = Python = Excel):**

| Measure | Value |
|---|---|
| Encounters | 27,891 |
| Patients | 974 |
| Total claim cost | 101,514,375.52 |
| Procedure lines | 47,701 |

## 6. Data Model & Schema

| Table | Rows |
|---|---|
| payers | 10 |
| organizations | 1 |
| patients | 974 |
| encounters | 27,891 |
| procedures | 47,701 |

`v_encounter_fact` joins encounters to payers and counts procedures per encounter. Procedures are aggregated per encounter **before** joining, because a direct join of encounters to procedures produces 60,922 rows and inflates total cost by 3.9 times.

**Data source:** A synthetic hospital dataset generated with AI by a mentor and shared with the author for training. The records do not describe real patients. Only aggregated results are published.

## 7. ERD - Entity Relationship Diagram

![ERD](visuals/p3_erd.png)

Encounters link to patients, payers and organizations; procedures link to encounters and patients.

## 8. Analysis & Metrics

**SQL (8 tasks):** data-quality checks, activity by year and month, class mix, payer breakdown, cost by class, top procedures, 30-day returns, and the reporting view.

**Python (5 tasks):** data profile, cost distribution and concentration, seasonality check, six-month outlook with a back-test over February 2021 to January 2022, and cleanup.

**Excel (2 tasks):** a Control Totals sheet (three Match checks) and two pivots: year by encounter class, and cost by payer.

**Power BI dashboard measures:** Encounters, Patients, Total Cost, Average Cost per Encounter, Encounters per Patient. Slicers: Year and Encounter class.

![Cost concentration](visuals/p3_cost_concentration.png)
![Forecast](visuals/p3_forecast.png)

## 9. Key Insights

- **Activity:** encounters grew from 1,336 in 2011 to a 2014 peak of 3,885, fell 36.4% in 2015 and reached 3,530 in 2021. February and March 2014 make up 42% of 2014.
- **Service mix:** ambulatory 44.9%, outpatient 22.6%, urgent care 13.1%, emergency 8.3%, wellness 6.9%, inpatient 4.1%. The mix shifted in 2011, 2014 and 2021.
- **Cost:** the average claim is 3,640 against a median of 279. The top 10% of encounters carry 66.6% of cost and the top 20% carry 89.9%. Ambulatory and urgent care carry 58.7% of cost.
- **Payers:** uninsured patients are 31.6% of encounters and about 48% of cost; Medicare is 40.8% of encounters and about 24% of cost.
- **Procedures:** the most frequent is the assessment of health and social care needs (4,596 lines). Electrical cardioversion is the biggest spend (1,383 lines, about 35.8M base cost).
- **Repeat visits:** 30-day return rates run from 75.2% (urgent care) to 22.5% (wellness).
- **Outlook:** 1,454 encounters expected from February to July 2022 (central case), 1,786 in the high case. The back-test under-predicted by about 36% in total, so the estimate is a floor.

## 10. Recommendations

1. **Plan capacity at the high case.** Staff for 1,786 encounters over February to July 2022, not 1,454, because the back-test came in about 36% low.
2. **Review the uninsured pathway.** It produces about 48% of cost from 31.6% of encounters, so enrolment and financial counselling there have the largest cost effect.
3. **Set a follow-up target for urgent care.** It is 13.1% of encounters but 23.0% of cost, averages 6,369 per encounter and has the highest 30-day return rate (75.2%).

The one-page memo is in `docs/p3_memo.pdf`.

## 11. Assumptions & Limitations

- **Dates are not fully reliable.** 22,328 of 47,701 procedure lines (47%) start after their encounter ended, 53 encounters fall more than a day after a recorded death, and 222 encounters overlap the previous one. Return rates and the outlook rest on encounter dates, so treat them as indicative.
- February 2022 has 1 encounter, so it is excluded from trends. 2022 is a partial year.
- 75 encounters last over 24 hours, and 89 have zero cost.
- Six payers show about 0% coverage, which looks like a data quirk.
- Depression screening appears under two codes with the same count.
- Seasonality is weak: March, May and November run 7 to 11% above a typical month, and all other months are within 3%.
- The outlook is a trend estimate from historical activity, not a clinical or financial forecast.

## 12. Future Enhancements

- Refresh the data and re-run the back-test as new months arrive.
- Break the outlook down by encounter class.
- Investigate the February to March 2014 surge and the spring 2021 surge with the hospital.
- Add a cost-per-payer coverage view once the coverage quirk is explained.

## 13. Deliverables

| File | Contents |
|---|---|
| `queries/p3_queries.sql` | Database setup, the view and all queries, each commented |
| `p3_analysis.xlsx` | Control Totals sheet and pivots |
| `notebooks/p3_analysis.ipynb` (+ HTML export) | Profile, cost analysis, seasonality check, six-month outlook with its test error; no patient-level rows |
| `reports/p3_report.pdf` | One-page Power BI dashboard export (the `.pbix` stays private) |
| `docs/p3_memo.pdf` | One page: seven answers, three recommendations, one data limitation |

## 14. Author

**Chiamaka Ijezie**

Data Analyst

- 🔗 [LinkedIn](https://www.linkedin.com/in/chiamaka-vanessa-ijezie-techieuj/)
- 💼 [GitHub](https://github.com/Ama-Amy)

---

*Last updated: December 2026*


