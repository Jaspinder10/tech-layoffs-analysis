# Tech Layoffs & Hiring Trends Analysis (2020–2023)

An end-to-end data analytics project examining global tech layoffs from **March 2020 to March 2023** using **MySQL**, **Microsoft Excel**, and **Tableau Public**. The pipeline cleans raw layoff records, validates key metrics through SQL exploratory analysis, and presents an interactive executive dashboard to track workforce reductions across time, industries, and geographies.

---

## Key Findings

* **Overall Scale:** Across **1,995** verified layoff events (cleaned from 2,361 raw records), **383,659** employees were laid off across **1,628** distinct companies.
* **Complete Shutdowns:** **116 companies** recorded a 100% workforce reduction (`percentage_laid_off = 1`), shutting down operations entirely.
* **Layoff Timeline:** After an initial pandemic spike in early 2020 and a relatively quiet 2021, layoffs surged sharply in late 2022—peaking in **November 2022** before hitting an all-time high in **January 2023**.
* **Hardest-Hit Industries:** **Consumer (45,182)** and **Retail (43,613)** accounted for the largest job cuts globally, followed by **Other (36,289)**, **Transportation (33,748)**, **Finance (28,344)**, and **Healthcare (25,953)**.
* **Geographic Concentration:** The **United States** led global layoffs with **256,559** employees impacted, followed by **India** at **35,993** (where **Education** was the single most affected sector).

---

## Tools & Workflow

| Stage | Tool | Key Operations |
| :--- | :--- | :--- |
| **Data Cleaning & Validation** | MySQL | Removed duplicates using window functions, standardized text/industry/country labels, formatted dates, handled nulls, and validated row counts (`2,361` raw → `1,995` clean rows). |
| **Exploratory Data Analysis** | MySQL | Queried total layoffs, distinct company counts, full shutdowns, rolling monthly trends, and industry/country rankings using CTEs and aggregations. |
| **Structured Workbook** | Microsoft Excel | Organized the verified `Clean_Data` sheet (`layoffs_analysis.xlsx`) with native date formatting for downstream BI reporting. |
| **Interactive Visualization** | Tableau Public | Built calculated fields (`Full Shutdowns`, `Companies Affected`, `INDEX() <= 10` dynamic Top 10 filter) and linked cross-sheet filters and map/bar actions. |

---

## Tableau Dashboard

**Live Interactive Dashboard:** [View on Tableau Public](https://public.tableau.com/app/profile/jaspinder.singh5120/viz/TechLayoffsHiringTrendsAnalysis2020-2023/TechLayoffsDashboard?publish=yes)

![Tech Layoffs Dashboard](images/dashboard.png)

### Dashboard Components
* **KPI Banner:** Real-time summary of Layoff Events (`1,995`), Full Shutdowns (`116`), Total Laid Off (`383,659`), and Companies Affected (`1,628`).
* **Layoffs Over Time:** Continuous monthly area chart (Mar 2020 – Mar 2023) highlighting the late-2022 and Jan 2023 surges.
* **Top 10 Industries:** Dynamically ranked horizontal bar chart powered by an `INDEX() <= 10` table calculation so rankings stay clean under any filter combination.
* **World Map by Country:** Filled geographic heat map with hover tooltips and click-to-filter interactivity.
* **Global Filters:** Dropdown filters for **Year of Date** and **Industry** applied across all worksheets, plus interactive click-filtering on the map and industry bars.

---

## Repository Structure

```text
tech-layoffs-analysis/
├── sql/                     # MySQL data cleaning and EDA scripts
├── excel/                   # Cleaned Excel workbook (layoffs_analysis.xlsx)
├── images/
│   └── dashboard.png        # High-resolution screenshot of the Tableau dashboard
├── .gitignore               # Excludes temporary/raw local files
└── README.md                # Project documentation and insights