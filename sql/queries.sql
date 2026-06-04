-- ============================================================
-- Bank Marketing Campaign — Business KPI Queries
-- Dataset: UCI Bank Marketing (41,188 records)
-- Author: Armando Aguilar Campos
-- ============================================================

-- ============================================================
-- QUERY 01: Overall Campaign Conversion Rate
-- Business question: What percentage of contacted clients
-- subscribed to a term deposit?
-- ============================================================
SELECT
    COUNT(*)                                        AS total_contacts,
    SUM(subscribed_flag)                            AS total_subscriptions,
    ROUND(AVG(subscribed_flag) * 100, 2)            AS conversion_rate_pct
FROM bank_marketing;


-- ============================================================
-- QUERY 02: Conversion Rate by Job Category
-- Business question: Which customer segments convert best?
-- Where should the bank focus its commercial effort?
-- ============================================================
SELECT
    job,
    COUNT(*)                                        AS total_contacts,
    SUM(subscribed_flag)                            AS subscriptions,
    ROUND(AVG(subscribed_flag) * 100, 2)            AS conversion_rate_pct
FROM bank_marketing
WHERE job IS NOT NULL
GROUP BY job
HAVING COUNT(*) > 100
ORDER BY conversion_rate_pct DESC;


-- ============================================================
-- QUERY 03: Conversion Rate by Education Level
-- Business question: Does education level correlate with
-- higher financial product adoption?
-- ============================================================
SELECT
    education,
    COUNT(*)                                        AS total_contacts,
    SUM(subscribed_flag)                            AS subscriptions,
    ROUND(AVG(subscribed_flag) * 100, 2)            AS conversion_rate_pct
FROM bank_marketing
WHERE education IS NOT NULL
GROUP BY education
ORDER BY conversion_rate_pct DESC;


-- ============================================================
-- QUERY 04: Conversion Rate by Contact Channel
-- Business question: Is telephone or cellular more effective?
-- Which channel has the best ROI?
-- ============================================================
SELECT
    contact,
    COUNT(*)                                        AS total_contacts,
    SUM(subscribed_flag)                            AS subscriptions,
    ROUND(AVG(subscribed_flag) * 100, 2)            AS conversion_rate_pct,
    ROUND(AVG(duration) / 60, 2)                   AS avg_call_duration_min
FROM bank_marketing
GROUP BY contact
ORDER BY conversion_rate_pct DESC;


-- ============================================================
-- QUERY 05: Optimal Call Duration Buckets
-- Business question: How long should a call last to maximize
-- conversion probability? (Helps train sales teams)
-- ============================================================
SELECT
    CASE
        WHEN duration < 60              THEN '< 1 min'
        WHEN duration BETWEEN 60  AND 179 THEN '1–3 min'
        WHEN duration BETWEEN 180 AND 299 THEN '3–5 min'
        WHEN duration BETWEEN 300 AND 599 THEN '5–10 min'
        ELSE '> 10 min'
    END                                             AS call_bucket,
    COUNT(*)                                        AS total_contacts,
    SUM(subscribed_flag)                            AS subscriptions,
    ROUND(AVG(subscribed_flag) * 100, 2)            AS conversion_rate_pct
FROM bank_marketing
GROUP BY call_bucket
ORDER BY conversion_rate_pct DESC;


-- ============================================================
-- QUERY 06: Monthly Campaign Performance
-- Business question: Which months drive the most conversions?
-- Should the bank concentrate campaigns seasonally?
-- ============================================================
SELECT
    month,
    COUNT(*)                                        AS total_contacts,
    SUM(subscribed_flag)                            AS subscriptions,
    ROUND(AVG(subscribed_flag) * 100, 2)            AS conversion_rate_pct
FROM bank_marketing
GROUP BY month
ORDER BY subscriptions DESC;


-- ============================================================
-- QUERY 07: Campaign Fatigue Analysis
-- Business question: Does contacting clients multiple times
-- hurt conversion? At what point does it become counterproductive?
-- Window functions: LAG(), SUM() OVER, AVG() OVER
-- ============================================================
WITH aggregated AS (
    SELECT
        campaign,
        COUNT(*)                                    AS total_clients,
        SUM(subscribed_flag)                        AS subscriptions,
        ROUND(AVG(subscribed_flag) * 100, 2)        AS conversion_rate_pct
    FROM bank_marketing
    WHERE campaign <= 10
    GROUP BY campaign
)
SELECT
    campaign                                        AS contact_attempts,
    total_clients,
    subscriptions,
    conversion_rate_pct,
    LAG(conversion_rate_pct)
        OVER (ORDER BY campaign)                    AS prev_attempt_conversion_pct,
    ROUND(
        conversion_rate_pct
        - LAG(conversion_rate_pct) OVER (ORDER BY campaign)
    , 2)                                            AS conversion_rate_change,
    SUM(subscriptions)
        OVER (ORDER BY campaign
              ROWS UNBOUNDED PRECEDING)             AS cumulative_subscriptions
FROM aggregated
ORDER BY campaign;


-- ============================================================
-- QUERY 08: Age Segmentation and Conversion
-- Business question: Which age groups are most receptive?
-- How should the bank segment its target audience?
-- ============================================================
WITH age_segments AS (
    SELECT
        CASE
            WHEN age < 25               THEN 'Under 25'
            WHEN age BETWEEN 25 AND 34  THEN '25–34'
            WHEN age BETWEEN 35 AND 44  THEN '35–44'
            WHEN age BETWEEN 45 AND 54  THEN '45–54'
            WHEN age BETWEEN 55 AND 64  THEN '55–64'
            ELSE '65+'
        END                                         AS age_group,
        subscribed_flag,
        duration
    FROM bank_marketing
)
SELECT
    age_group,
    COUNT(*)                                        AS total_contacts,
    SUM(subscribed_flag)                            AS subscriptions,
    ROUND(AVG(subscribed_flag) * 100, 2)            AS conversion_rate_pct,
    ROUND(AVG(duration) / 60, 2)                   AS avg_call_min
FROM age_segments
GROUP BY age_group
ORDER BY conversion_rate_pct DESC;


-- ============================================================
-- QUERY 09: Previous Campaign Outcome Impact
-- Business question: Do clients who responded positively
-- to past campaigns convert better in the current one?
-- Window functions: RANK() OVER, SUM() OVER ()
-- ============================================================
WITH outcome_stats AS (
    SELECT
        poutcome,
        COUNT(*)                                    AS total_contacts,
        SUM(subscribed_flag)                        AS subscriptions,
        ROUND(AVG(subscribed_flag) * 100, 2)        AS conversion_rate_pct,
        ROUND(AVG(duration) / 60, 2)               AS avg_call_min
    FROM bank_marketing
    GROUP BY poutcome
)
SELECT
    poutcome,
    total_contacts,
    subscriptions,
    conversion_rate_pct,
    avg_call_min,
    RANK()
        OVER (ORDER BY conversion_rate_pct DESC)    AS conversion_rank,
    ROUND(
        subscriptions * 100.0
        / SUM(subscriptions) OVER ()
    , 2)                                            AS pct_of_total_subscriptions
FROM outcome_stats
ORDER BY conversion_rate_pct DESC;


-- ============================================================
-- QUERY 10: Macroeconomic Context and Conversion
-- Business question: How does the Euribor rate affect
-- client willingness to subscribe to term deposits?
-- ============================================================
WITH euribor_buckets AS (
    SELECT
        CASE
            WHEN euribor3m < 1.5        THEN 'Very Low (< 1.5%)'
            WHEN euribor3m BETWEEN 1.5 AND 3.0 THEN 'Low (1.5–3%)'
            WHEN euribor3m BETWEEN 3.0 AND 4.5 THEN 'Medium (3–4.5%)'
            ELSE 'High (> 4.5%)'
        END                                         AS euribor_range,
        euribor3m,
        subscribed_flag
    FROM bank_marketing
)
SELECT
    euribor_range,
    COUNT(*)                                        AS total_contacts,
    SUM(subscribed_flag)                            AS subscriptions,
    ROUND(AVG(subscribed_flag) * 100, 2)            AS conversion_rate_pct,
    ROUND(AVG(euribor3m), 3)                       AS avg_euribor
FROM euribor_buckets
GROUP BY euribor_range
ORDER BY avg_euribor;


-- ============================================================
-- QUERY 11: High-Value Client Profile (Subquery)
-- Business question: What does a high-conversion client
-- look like? Build an ideal target profile.
-- ============================================================
WITH client_profile AS (
    SELECT
        job,
        education,
        marital,
        housing,
        loan,
        contact,
        poutcome,
        COUNT(*)                                    AS total,
        SUM(subscribed_flag)                        AS subscriptions,
        ROUND(AVG(subscribed_flag) * 100, 2)        AS conversion_rate_pct
    FROM bank_marketing
    WHERE job IS NOT NULL
      AND education IS NOT NULL
    GROUP BY job, education, marital, housing, loan, contact, poutcome
    HAVING COUNT(*) >= 30
)
SELECT *
FROM client_profile
WHERE conversion_rate_pct = (
    SELECT MAX(conversion_rate_pct) FROM client_profile
)
ORDER BY total DESC;


-- ============================================================
-- QUERY 12: Conversion Rate Ranking by Job and Month
-- (Window Function: RANK + PARTITION)
-- Business question: For each job category, which month
-- historically performs best? Useful for campaign scheduling.
-- ============================================================
WITH monthly_job AS (
    SELECT
        job,
        month,
        COUNT(*)                                    AS total_contacts,
        SUM(subscribed_flag)                        AS subscriptions,
        ROUND(AVG(subscribed_flag) * 100, 2)        AS conversion_rate_pct
    FROM bank_marketing
    WHERE job IS NOT NULL
    GROUP BY job, month
    HAVING COUNT(*) >= 20
),
ranked AS (
    SELECT
        job,
        month,
        total_contacts,
        subscriptions,
        conversion_rate_pct,
        RANK() OVER (
            PARTITION BY job
            ORDER BY conversion_rate_pct DESC
        )                                           AS month_rank
    FROM monthly_job
)
SELECT *
FROM ranked
WHERE month_rank = 1
ORDER BY conversion_rate_pct DESC;

-- ============================================================
-- QUERY 13: Macroeconomic Context and Conversion (Window Function)
-- Business question: How does the Euribor rate affect
-- client willingness to subscribe to term deposits?
-- Window functions: AVG() OVER (ROWS BETWEEN), deviation from mean
-- ============================================================
WITH euribor_granular AS (
    SELECT
        ROUND(euribor3m, 1)                         AS euribor_rate,
        COUNT(*)                                    AS total_contacts,
        SUM(subscribed_flag)                        AS subscriptions,
        ROUND(AVG(subscribed_flag) * 100, 2)        AS conversion_rate_pct
    FROM bank_marketing
    GROUP BY ROUND(euribor3m, 1)
    HAVING COUNT(*) >= 50
)
SELECT
    euribor_rate,
    total_contacts,
    subscriptions,
    conversion_rate_pct,
    ROUND(
        AVG(conversion_rate_pct) OVER (
            ORDER BY euribor_rate
            ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING
        )
    , 2)                                            AS smoothed_conversion_rate,
    ROUND(
        conversion_rate_pct - AVG(conversion_rate_pct) OVER ()
    , 2)                                            AS deviation_from_global_avg,
    SUM(subscriptions)
        OVER (ORDER BY euribor_rate
              ROWS UNBOUNDED PRECEDING)             AS cumulative_subscriptions
FROM euribor_granular
ORDER BY euribor_rate;