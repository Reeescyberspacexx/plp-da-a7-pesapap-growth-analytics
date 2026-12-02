-- ============================================================================
-- PesaPap Growth Analytics - SQL Query Suite
-- ============================================================================

-- [validation] Data Validation: Identify transactions occurring before a user's signup_date
SELECT
    COUNT(*) AS total_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS pre_signup_txns,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_invalid,
    COUNT(DISTINCT CASE WHEN t.txn_date < u.signup_date THEN t.user_id END) AS affected_users
FROM transactions t
JOIN users u ON t.user_id = u.user_id;

-- [a] Question A: What is the overall platform transaction volume, active user count, total revenue (TPV), and average transaction value (ATV) on valid post-signup transactions?
SELECT
    COUNT(t.txn_id) AS valid_transactions,
    COUNT(DISTINCT t.user_id) AS active_transacting_users,
    ROUND(SUM(t.amount), 2) AS total_tpv_kes,
    ROUND(AVG(t.amount), 2) AS avg_txn_value_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date;

-- [b] Question B: Which products drive the highest transaction volume, total payment volume (TPV), and share of revenue?
SELECT
    t.product,
    COUNT(t.txn_id) AS txn_count,
    COUNT(DISTINCT t.user_id) AS unique_users,
    ROUND(SUM(t.amount), 2) AS total_tpv_kes,
    ROUND(AVG(t.amount), 2) AS avg_txn_value_kes,
    ROUND(100.0 * SUM(t.amount) / (
        SELECT SUM(t2.amount)
        FROM transactions t2
        JOIN users u2 ON t2.user_id = u2.user_id
        WHERE t2.txn_date >= u2.signup_date
    ), 2) AS tpv_share_pct
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
ORDER BY total_tpv_kes DESC;

-- [c] Question C: How do counties compare in registered users, active transacting users, total TPV, and TPV per registered user?
SELECT
    u.county,
    COUNT(DISTINCT u.user_id) AS registered_users,
    COUNT(DISTINCT t.user_id) AS active_users,
    COUNT(t.txn_id) AS total_txns,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS total_tpv_kes,
    ROUND(COALESCE(SUM(t.amount), 0) / COUNT(DISTINCT u.user_id), 2) AS tpv_per_registered_user
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
    AND t.txn_date >= u.signup_date
GROUP BY u.county
ORDER BY total_tpv_kes DESC;

-- [d] Question D: Which acquisition channels bring the highest quality users based on activation rate, TPV, and onboarding conversion?
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS total_users,
    COUNT(DISTINCT t.user_id) AS transacting_users,
    ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 2) AS txn_activation_rate_pct,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS total_tpv_kes,
    ROUND(COALESCE(SUM(t.amount), 0) / COUNT(DISTINCT u.user_id), 2) AS arpu_kes
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
    AND t.txn_date >= u.signup_date
GROUP BY u.acquisition_channel
ORDER BY total_tpv_kes DESC;

-- [e] Question E: Which counties have generated more than KES 2,000,000 in valid transaction volume and at least 1,400 transactions?
SELECT
    u.county,
    COUNT(t.txn_id) AS total_txns,
    ROUND(SUM(t.amount), 2) AS total_tpv_kes,
    ROUND(AVG(t.amount), 2) AS avg_txn_value_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.county
HAVING SUM(t.amount) > 2000000 AND COUNT(t.txn_id) >= 1400
ORDER BY total_tpv_kes DESC;

-- [f] Question F: Who are the top 10 highest-spending valid users, and how do they rank overall using a window function?
SELECT
    u.user_id,
    u.county,
    u.acquisition_channel,
    COUNT(t.txn_id) AS txn_count,
    ROUND(SUM(t.amount), 2) AS total_spent_kes,
    RANK() OVER (ORDER BY SUM(t.amount) DESC) AS spending_rank
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.user_id, u.county, u.acquisition_channel
ORDER BY total_spent_kes DESC
LIMIT 10;

-- [g] Question G: What is the monthly TPV trend, month-over-month (MoM) growth rate, and calendar completeness status? (Uses CTE, CASE WHEN, and LAG)
WITH monthly_tpv AS (
    SELECT
        strftime('%Y-%m', t.txn_date) AS txn_month,
        COUNT(t.txn_id) AS txn_count,
        COUNT(DISTINCT t.user_id) AS active_users,
        ROUND(SUM(t.amount), 2) AS tpv_kes
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY strftime('%Y-%m', t.txn_date)
)
SELECT
    txn_month,
    txn_count,
    active_users,
    tpv_kes,
    LAG(tpv_kes) OVER (ORDER BY txn_month) AS prev_month_tpv,
    ROUND(100.0 * (tpv_kes - LAG(tpv_kes) OVER (ORDER BY txn_month))
          / LAG(tpv_kes) OVER (ORDER BY txn_month), 2) AS mom_growth_pct,
    CASE
        WHEN txn_month = '2026-01' THEN 'Partial Start (Jan 15-31)'
        WHEN txn_month = '2026-06' THEN 'Partial End (Jun 1-13)'
        ELSE 'Full Month'
    END AS period_completeness
FROM monthly_tpv
ORDER BY txn_month;

-- [h] Question H: How are valid transactions distributed across spend tiers (High, Medium, Low), and how does each tier's TPV compare to the next tier down? (Uses CTE, CASE WHEN, and LAG)
WITH tiered_txns AS (
    SELECT
        t.txn_id,
        t.amount,
        CASE
            WHEN t.amount >= 2000 THEN 'High (>= 2,000 KES)'
            WHEN t.amount >= 750 THEN 'Medium (750 - 1,999 KES)'
            ELSE 'Low (< 750 KES)'
        END AS spend_tier,
        CASE
            WHEN t.amount >= 2000 THEN 1
            WHEN t.amount >= 750 THEN 2
            ELSE 3
        END AS tier_order
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
),
tier_summary AS (
    SELECT
        spend_tier,
        tier_order,
        COUNT(*) AS txn_count,
        ROUND(SUM(amount), 2) AS tier_tpv_kes,
        ROUND(AVG(amount), 2) AS avg_amount_kes
    FROM tiered_txns
    GROUP BY spend_tier, tier_order
)
SELECT
    spend_tier,
    txn_count,
    tier_tpv_kes,
    avg_amount_kes,
    LAG(tier_tpv_kes) OVER (ORDER BY tier_order) AS higher_tier_tpv,
    ROUND(tier_tpv_kes - LAG(tier_tpv_kes) OVER (ORDER BY tier_order), 2) AS diff_from_higher_tier_kes
FROM tier_summary
ORDER BY tier_order;
