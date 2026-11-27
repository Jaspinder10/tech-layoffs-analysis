-- =============================================================
-- TECH LAYOFFS ANALYSIS (2020-2023)
-- Step 2 of 3: Data cleaning
-- -------------------------------------------------------------
-- Run order : 01_create_and_load_raw_data.sql -> 02 (this file)
--                                             -> 03_exploratory_analysis.sql
-- Input     : layoffs_raw   (2,361 rows, created in Step 1)
-- Output    : layoffs_clean (1,995 rows, ready for analysis/Tableau)
--
-- Golden rule: the raw table is never edited. All work happens on
-- copies, so the original is always there to check against.
--
-- What this script does
--   1. Copy the raw data into a working (staging) table
--   2. Turn 'NULL' text and blank cells into real NULLs
--   3. Remove extra spaces from text values
--   4. Standardise inconsistent labels (industry, country)
--   5. Build the clean table with proper data types and flag
--      duplicate rows with ROW_NUMBER()
--   6. Delete the duplicate rows
--   7. Fill missing industry values from the same company
--   8. Remove rows that carry no layoff information
--   9. Final checks
--
-- Each fix is preceded by a SELECT that shows the problem first,
-- so you can see exactly what is being changed and why.
-- =============================================================

USE world_layoffs;

-- MySQL Workbench blocks UPDATE/DELETE without a key column by
-- default ("safe updates"). Switch it off for this script only;
-- it is switched back on at the end.
SET SQL_SAFE_UPDATES = 0;


-- -------------------------------------------------------------
-- STEP 1: Working copy of the raw data
-- -------------------------------------------------------------
DROP TABLE IF EXISTS layoffs_staging;

CREATE TABLE layoffs_staging (
    company               VARCHAR(100),
    location              VARCHAR(100),
    industry              VARCHAR(50),
    total_laid_off        VARCHAR(20),
    percentage_laid_off   VARCHAR(20),
    `date`                VARCHAR(20),
    stage                 VARCHAR(50),
    country               VARCHAR(50),
    funds_raised_millions VARCHAR(20)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

INSERT INTO layoffs_staging
SELECT * FROM layoffs_raw;


-- -------------------------------------------------------------
-- STEP 2: 'NULL' written as a word, and blank cells -> real NULL
-- -------------------------------------------------------------
-- The raw file has the word 'NULL' in place of missing values
-- (740 times in total_laid_off alone). The database sees it as
-- text, not as "missing", so it would break counts and sums.
SELECT
    SUM(total_laid_off = 'NULL')      AS null_text_in_total_laid_off,
    SUM(percentage_laid_off = 'NULL') AS null_text_in_percentage,
    SUM(industry IN ('NULL', ''))     AS missing_industry
FROM layoffs_staging;

UPDATE layoffs_staging
SET company               = NULLIF(NULLIF(company, 'NULL'), ''),
    location              = NULLIF(NULLIF(location, 'NULL'), ''),
    industry              = NULLIF(NULLIF(industry, 'NULL'), ''),
    total_laid_off        = NULLIF(NULLIF(total_laid_off, 'NULL'), ''),
    percentage_laid_off   = NULLIF(NULLIF(percentage_laid_off, 'NULL'), ''),
    `date`                = NULLIF(NULLIF(`date`, 'NULL'), ''),
    stage                 = NULLIF(NULLIF(stage, 'NULL'), ''),
    country               = NULLIF(NULLIF(country, 'NULL'), ''),
    funds_raised_millions = NULLIF(NULLIF(funds_raised_millions, 'NULL'), '');


-- -------------------------------------------------------------
-- STEP 3: Remove leading / trailing spaces
-- -------------------------------------------------------------
-- 'WeWork ' and 'WeWork' should be the same company.
-- Comparing lengths catches the spaces (expect 11 rows).
SELECT company
FROM layoffs_staging
WHERE LENGTH(company) <> LENGTH(TRIM(company));

UPDATE layoffs_staging
SET company  = TRIM(company),
    location = TRIM(location),
    industry = TRIM(industry),
    stage    = TRIM(stage),
    country  = TRIM(country);


-- -------------------------------------------------------------
-- STEP 4: Standardise labels
-- -------------------------------------------------------------
-- 4a. Crypto appears as 'Crypto', 'CryptoCurrency' and
--     'Crypto Currency'. Group them under one name.
SELECT DISTINCT industry
FROM layoffs_staging
WHERE industry LIKE 'Crypto%';

UPDATE layoffs_staging
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

-- 4b. 'United States.' has a stray full stop.
SELECT DISTINCT country
FROM layoffs_staging
WHERE country LIKE 'United States%';

UPDATE layoffs_staging
SET country = TRIM(TRAILING '.' FROM country);


-- -------------------------------------------------------------
-- STEP 5: Clean table with proper data types + duplicate flag
-- -------------------------------------------------------------
-- There is no ID column, so a duplicate is a row where ALL nine
-- columns match another row. ROW_NUMBER() numbers each group of
-- identical rows 1, 2, 3...; anything above 1 is a repeat.
-- At the same time, text becomes proper types:
--   '3/6/2023' -> DATE,  '500' -> INT,  '0.05' -> DECIMAL.
-- (Spaces and labels were fixed first, otherwise copies that
--  differ only by a space or spelling would be missed.)
DROP TABLE IF EXISTS layoffs_clean;

CREATE TABLE layoffs_clean (
    company               VARCHAR(100),
    location              VARCHAR(100),
    industry              VARCHAR(50),
    total_laid_off        INT,
    percentage_laid_off   DECIMAL(6,4),
    `date`                DATE,
    stage                 VARCHAR(50),
    country               VARCHAR(50),
    funds_raised_millions DECIMAL(12,4),
    row_num               INT
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

INSERT INTO layoffs_clean
SELECT
    company,
    location,
    industry,
    CAST(total_laid_off AS SIGNED),
    CAST(percentage_laid_off AS DECIMAL(6,4)),
    STR_TO_DATE(`date`, '%m/%d/%Y'),
    stage,
    country,
    CAST(funds_raised_millions AS DECIMAL(12,4)),
    ROW_NUMBER() OVER (
        PARTITION BY company, location, industry, total_laid_off,
                     percentage_laid_off, `date`, stage, country,
                     funds_raised_millions
        ORDER BY company
    ) AS row_num
FROM layoffs_staging;

-- Look at the duplicates before deleting them (expect 5 rows)
SELECT *
FROM layoffs_clean
WHERE row_num > 1;


-- -------------------------------------------------------------
-- STEP 6: Delete duplicate rows (the first copy is kept)
-- -------------------------------------------------------------
DELETE FROM layoffs_clean
WHERE row_num > 1;


-- -------------------------------------------------------------
-- STEP 7: Fill missing industry from the same company
-- -------------------------------------------------------------
-- Airbnb, Juul and Carvana each have one row with no industry,
-- but another row for the same company does have it. Copy it.
-- (Carvana shows twice in this preview because it has two rows
--  to copy from; it is still only one row being filled.)
SELECT t1.company, t1.industry AS missing, t2.industry AS filled_with
FROM layoffs_clean t1
JOIN layoffs_clean t2
  ON t1.company = t2.company
WHERE t1.industry IS NULL
  AND t2.industry IS NOT NULL;

UPDATE layoffs_clean t1
JOIN layoffs_clean t2
  ON t1.company = t2.company
SET t1.industry = t2.industry
WHERE t1.industry IS NULL
  AND t2.industry IS NOT NULL;

-- Bally's Interactive appears only once, so there is nothing
-- reliable to copy from. Its industry is left as NULL rather
-- than guessed.


-- -------------------------------------------------------------
-- STEP 8: Remove rows with no layoff numbers at all
-- -------------------------------------------------------------
-- If both total_laid_off and percentage_laid_off are missing, the
-- row says nothing about the size of the layoff and would only
-- inflate counts. (Expect 361 rows.)
SELECT COUNT(*) AS rows_without_layoff_data
FROM layoffs_clean
WHERE total_laid_off IS NULL
  AND percentage_laid_off IS NULL;

DELETE FROM layoffs_clean
WHERE total_laid_off IS NULL
  AND percentage_laid_off IS NULL;

-- The helper column has done its job
ALTER TABLE layoffs_clean
DROP COLUMN row_num;


-- -------------------------------------------------------------
-- STEP 9: Final checks
-- -------------------------------------------------------------
-- Expect 1,995 rows
SELECT COUNT(*) AS clean_row_count
FROM layoffs_clean;

-- Expect 2020-03-11 to 2023-03-06
SELECT MIN(`date`) AS first_date, MAX(`date`) AS last_date
FROM layoffs_clean;

-- One clean list of industries, no spelling variants
SELECT DISTINCT industry
FROM layoffs_clean
ORDER BY industry;

SET SQL_SAFE_UPDATES = 1;
