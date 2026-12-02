-- [validation] Count transactions occurring before the user's signup_date
SELECT
    COUNT(*) AS total_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS pre_signup_txns,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_invalid
FROM transactions t
JOIN users u ON t.user_id = u.user_id;

-- [a] Total transaction value and count by product (valid post-signup transactions)
SELECT
    t.product,
    COUNT(t.txn_id) AS txn_count,
    ROUND(SUM(t.amount), 2) AS total_value_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
ORDER BY total_value_kes DESC;

-- [b] Top five counties by total transaction value
SELECT
    u.county,
    COUNT(t.txn_id) AS txn_count,
    ROUND(SUM(t.amount), 2) AS total_value_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.county
ORDER BY total_value_kes DESC
LIMIT 5;

-- [c] Monthly transaction value and running total using strftime and a window function
SELECT
    strftime('%Y-%m', t.txn_date) AS txn_month,
    COUNT(t.txn_id) AS txn_count,
    ROUND(SUM(t.amount), 2) AS monthly_value_kes,
    ROUND(SUM(SUM(t.amount)) OVER (ORDER BY strftime('%Y-%m', t.txn_date)), 2) AS running_total_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY strftime('%Y-%m', t.txn_date)
ORDER BY txn_month;

-- [d] Total transaction value by acquisition channel using a JOIN
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS registered_users,
    COUNT(t.txn_id) AS txn_count,
    ROUND(SUM(t.amount), 2) AS total_value_kes
FROM users u
JOIN transactions t ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.acquisition_channel
ORDER BY total_value_kes DESC;

-- [e] Top ten users by total transaction value with RANK()
SELECT
    u.user_id,
    u.county,
    u.acquisition_channel,
    COUNT(t.txn_id) AS txn_count,
    ROUND(SUM(t.amount), 2) AS total_value_kes,
    RANK() OVER (ORDER BY SUM(t.amount) DESC) AS user_rank
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.user_id, u.county, u.acquisition_channel
ORDER BY total_value_kes DESC
LIMIT 10;

-- [f] Products whose average transaction exceeds KES 1,300 using HAVING
SELECT
    t.product,
    COUNT(t.txn_id) AS txn_count,
    ROUND(AVG(t.amount), 2) AS avg_txn_value_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
HAVING AVG(t.amount) > 1300
ORDER BY avg_txn_value_kes DESC;

-- [g] Number of users in each value tier (High >= KES 10,000, Medium >= KES 4,000, else Low) using CTE, CASE WHEN, and LAG
WITH user_spend AS (
    SELECT
        t.user_id,
        SUM(t.amount) AS total_spent
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY t.user_id
),
tiered_users AS (
    SELECT
        user_id,
        total_spent,
        CASE
            WHEN total_spent >= 10000 THEN 'High (>= KES 10,000)'
            WHEN total_spent >= 4000 THEN 'Medium (>= KES 4,000)'
            ELSE 'Low (< KES 4,000)'
        END AS value_tier,
        CASE
            WHEN total_spent >= 10000 THEN 1
            WHEN total_spent >= 4000 THEN 2
            ELSE 3
        END AS tier_order
    FROM user_spend
),
tier_counts AS (
    SELECT
        value_tier,
        tier_order,
        COUNT(user_id) AS user_count,
        ROUND(SUM(total_spent), 2) AS tier_value_kes
    FROM tiered_users
    GROUP BY value_tier, tier_order
)
SELECT
    value_tier,
    user_count,
    tier_value_kes,
    LAG(user_count) OVER (ORDER BY tier_order) AS prev_tier_users,
    user_count - LAG(user_count) OVER (ORDER BY tier_order) AS user_diff_from_prev_tier
FROM tier_counts
ORDER BY tier_order;

-- [h] Month-over-month change in active users (COUNT(DISTINCT user_id)) using CTE, CASE WHEN, and LAG
WITH monthly_active AS (
    SELECT
        strftime('%Y-%m', t.txn_date) AS txn_month,
        COUNT(DISTINCT t.user_id) AS active_users
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY strftime('%Y-%m', t.txn_date)
)
SELECT
    txn_month,
    active_users,
    LAG(active_users) OVER (ORDER BY txn_month) AS prev_month_active_users,
    active_users - LAG(active_users) OVER (ORDER BY txn_month) AS mom_user_change,
    ROUND(100.0 * (active_users - LAG(active_users) OVER (ORDER BY txn_month))
          / LAG(active_users) OVER (ORDER BY txn_month), 2) AS mom_user_growth_pct,
    CASE
        WHEN txn_month IN ('2026-01', '2026-06') THEN 'Partial Month'
        ELSE 'Full Month'
    END AS period_status
FROM monthly_active
ORDER BY txn_month;
