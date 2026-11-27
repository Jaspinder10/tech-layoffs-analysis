-- =============================================================
-- TECH LAYOFFS ANALYSIS (2020-2023)
-- Step 3 of 3: Exploratory data analysis
-- -------------------------------------------------------------
-- Run order : 01_create_and_load_raw_data.sql
--             -> 02_data_cleaning.sql -> 03 (this file)
-- Input     : layoffs_clean (1,995 rows, created in Step 2)
--
-- Each query answers one business question, written above it.
--
-- A note on totals: some companies reported only a percentage,
-- not a headcount. SUM() skips those NULLs, so every total below
-- is the number of layoffs that were actually reported - the
-- true figure is higher.
-- =============================================================

USE world_layoffs;


-- -------------------------------------------------------------
-- Q1. What does the dataset cover overall?
-- -------------------------------------------------------------
SELECT
    COUNT(*)                AS layoff_events,
    COUNT(DISTINCT company) AS companies,
    COUNT(DISTINCT country) AS countries,
    SUM(total_laid_off)     AS total_laid_off,
    MIN(`date`)             AS first_date,
    MAX(`date`)             AS last_date
FROM layoffs_clean;


-- -------------------------------------------------------------
-- Q2. What were the 10 largest single layoff events?
-- -------------------------------------------------------------
SELECT company, country, industry, `date`, total_laid_off
FROM layoffs_clean
WHERE total_laid_off IS NOT NULL
ORDER BY total_laid_off DESC
LIMIT 10;


-- -------------------------------------------------------------
-- Q3. Which companies laid off 100% of staff (shut down),
--     and which of them had raised the most money?
-- -------------------------------------------------------------
SELECT COUNT(*) AS companies_fully_shut_down
FROM layoffs_clean
WHERE percentage_laid_off = 1;

SELECT company, country, industry, stage, funds_raised_millions
FROM layoffs_clean
WHERE percentage_laid_off = 1
  AND funds_raised_millions IS NOT NULL
ORDER BY funds_raised_millions DESC
LIMIT 10;


-- -------------------------------------------------------------
-- Q4. Which 10 companies laid off the most people in total?
-- -------------------------------------------------------------
SELECT company, SUM(total_laid_off) AS total_laid_off
FROM layoffs_clean
GROUP BY company
HAVING SUM(total_laid_off) IS NOT NULL
ORDER BY total_laid_off DESC
LIMIT 10;


-- -------------------------------------------------------------
-- Q5. Which industries were hit hardest?
--     The share column shows how concentrated the layoffs were.
-- -------------------------------------------------------------
SELECT
    industry,
    SUM(total_laid_off) AS total_laid_off,
    ROUND(100 * SUM(total_laid_off) / SUM(SUM(total_laid_off)) OVER (), 1)
        AS pct_of_all_layoffs
FROM layoffs_clean
WHERE industry IS NOT NULL
GROUP BY industry
ORDER BY total_laid_off DESC;


-- -------------------------------------------------------------
-- Q6. Which 10 countries saw the most layoffs?
-- -------------------------------------------------------------
SELECT country, SUM(total_laid_off) AS total_laid_off
FROM layoffs_clean
GROUP BY country
HAVING SUM(total_laid_off) IS NOT NULL
ORDER BY total_laid_off DESC
LIMIT 10;


-- -------------------------------------------------------------
-- Q7. India deep-dive: which industries drove layoffs in India?
-- -------------------------------------------------------------
SELECT
    industry,
    COUNT(*)            AS layoff_events,
    SUM(total_laid_off) AS total_laid_off
FROM layoffs_clean
WHERE country = 'India'
GROUP BY industry
ORDER BY total_laid_off DESC;


-- -------------------------------------------------------------
-- Q8. How did layoffs change year to year?
--     LAG() brings the previous year's total onto the same row,
--     so the change can be calculated directly.
--     (2020 starts in March; 2023 ends on 6 March.)
-- -------------------------------------------------------------
WITH yearly AS (
    SELECT YEAR(`date`)        AS layoff_year,
           SUM(total_laid_off) AS total_laid_off
    FROM layoffs_clean
    WHERE `date` IS NOT NULL
    GROUP BY YEAR(`date`)
)
SELECT
    layoff_year,
    total_laid_off,
    LAG(total_laid_off) OVER (ORDER BY layoff_year) AS previous_year,
    total_laid_off - LAG(total_laid_off) OVER (ORDER BY layoff_year)
        AS change_vs_previous_year
FROM yearly
ORDER BY layoff_year;


-- -------------------------------------------------------------
-- Q9. Month by month, with a running (cumulative) total.
--     SUM() OVER (ORDER BY month) adds each month to all the
--     months before it.
-- -------------------------------------------------------------
WITH monthly AS (
    SELECT DATE_FORMAT(`date`, '%Y-%m') AS layoff_month,
           SUM(total_laid_off)          AS total_laid_off
    FROM layoffs_clean
    WHERE `date` IS NOT NULL
    GROUP BY DATE_FORMAT(`date`, '%Y-%m')
)
SELECT
    layoff_month,
    total_laid_off,
    SUM(total_laid_off) OVER (ORDER BY layoff_month) AS running_total
FROM monthly
ORDER BY layoff_month;


-- -------------------------------------------------------------
-- Q10. Top 5 companies by layoffs in each year.
--      DENSE_RANK() ranks companies within each year. Tied
--      companies share a rank, so a year can show more than 5.
-- -------------------------------------------------------------
WITH company_year AS (
    SELECT company,
           YEAR(`date`)        AS layoff_year,
           SUM(total_laid_off) AS total_laid_off
    FROM layoffs_clean
    WHERE `date` IS NOT NULL
      AND total_laid_off IS NOT NULL
    GROUP BY company, YEAR(`date`)
),
ranked AS (
    SELECT company, layoff_year, total_laid_off,
           DENSE_RANK() OVER (PARTITION BY layoff_year
                              ORDER BY total_laid_off DESC) AS year_rank
    FROM company_year
)
SELECT layoff_year, year_rank, company, total_laid_off
FROM ranked
WHERE year_rank <= 5
ORDER BY layoff_year, year_rank;


-- -------------------------------------------------------------
-- Q11. Does company stage matter? Layoffs by funding stage.
-- -------------------------------------------------------------
SELECT
    stage,
    COUNT(*)            AS layoff_events,
    SUM(total_laid_off) AS total_laid_off
FROM layoffs_clean
WHERE stage IS NOT NULL
GROUP BY stage
ORDER BY total_laid_off DESC;


-- -------------------------------------------------------------
-- Export for Tableau
-- In MySQL Workbench: run this query, then click "Export" in the
-- result grid and save it as CSV. The same output is already
-- saved in data/layoffs_clean.csv.
-- -------------------------------------------------------------
SELECT *
FROM layoffs_clean
ORDER BY `date` DESC, company;
