-- [validation] Check transactions occurring before user signup_date
SELECT
    COUNT(*) AS total_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS pre_signup_txns,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_invalid
FROM transactions t
JOIN users u ON t.user_id = u.user_id;

-- [a] Platform valid transactions, active users, total TPV, and average transaction value (ATV)
SELECT
    COUNT(t.txn_id) AS valid_txns,
    COUNT(DISTINCT t.user_id) AS active_users,
    ROUND(SUM(t.amount), 2) AS total_tpv_kes,
    ROUND(AVG(t.amount), 2) AS atv_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date;

-- [b] Transaction volume, TPV, and revenue share by product
SELECT
    t.product,
    COUNT(t.txn_id) AS txns,
    ROUND(SUM(t.amount), 2) AS tpv_kes,
    ROUND(100.0 * SUM(t.amount) / (
        SELECT SUM(t2.amount) FROM transactions t2
        JOIN users u2 ON t2.user_id = u2.user_id WHERE t2.txn_date >= u2.signup_date
    ), 2) AS tpv_share_pct
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
ORDER BY tpv_kes DESC;

-- [c] Registered users, active users, transactions, and TPV across all counties
SELECT
    u.county,
    COUNT(DISTINCT u.user_id) AS users,
    COUNT(DISTINCT t.user_id) AS active_users,
    COUNT(t.txn_id) AS txns,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS tpv_kes
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id AND t.txn_date >= u.signup_date
GROUP BY u.county
ORDER BY tpv_kes DESC;

-- [d] User activation rate, TPV, and ARPU by acquisition channel
SELECT
    u.acquisition_channel AS channel,
    COUNT(DISTINCT u.user_id) AS users,
    COUNT(DISTINCT t.user_id) AS active_users,
    ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 2) AS activation_pct,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS tpv_kes,
    ROUND(COALESCE(SUM(t.amount), 0) / COUNT(DISTINCT u.user_id), 2) AS arpu_kes
FROM users u
LEFT JOIN transactions t ON u.user_id = t.user_id AND t.txn_date >= u.signup_date
GROUP BY u.acquisition_channel
ORDER BY tpv_kes DESC;

-- [e] High-volume counties with TPV > 2,000,000 KES and at least 1,400 valid transactions
SELECT
    u.county,
    COUNT(t.txn_id) AS txns,
    ROUND(SUM(t.amount), 2) AS tpv_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.county
HAVING SUM(t.amount) > 2000000 AND COUNT(t.txn_id) >= 1400
ORDER BY tpv_kes DESC;

-- [f] Top 10 highest-spending valid users ranked with a window function
SELECT
    u.user_id,
    u.county,
    u.acquisition_channel AS channel,
    COUNT(t.txn_id) AS txns,
    ROUND(SUM(t.amount), 2) AS spent_kes,
    RANK() OVER (ORDER BY SUM(t.amount) DESC) AS spend_rank
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.user_id, u.county, u.acquisition_channel
ORDER BY spent_kes DESC
LIMIT 10;

-- [g] Monthly TPV, MoM growth using LAG, and period completeness using CTE and CASE WHEN
WITH monthly AS (
    SELECT
        strftime('%Y-%m', t.txn_date) AS month,
        COUNT(t.txn_id) AS txns,
        ROUND(SUM(t.amount), 2) AS tpv_kes
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY strftime('%Y-%m', t.txn_date)
)
SELECT
    month,
    txns,
    tpv_kes,
    LAG(tpv_kes) OVER (ORDER BY month) AS prev_tpv,
    ROUND(100.0 * (tpv_kes - LAG(tpv_kes) OVER (ORDER BY month)) / LAG(tpv_kes) OVER (ORDER BY month), 2) AS mom_pct,
    CASE WHEN month IN ('2026-01', '2026-06') THEN 'Partial' ELSE 'Full' END AS status
FROM monthly
ORDER BY month;

-- [h] Transaction spend tiers using CTE and CASE WHEN, comparing each tier to the prior tier via LAG
WITH tiers AS (
    SELECT
        CASE
            WHEN t.amount >= 2000 THEN 'High (>=2000)'
            WHEN t.amount >= 750 THEN 'Medium (750-1999)'
            ELSE 'Low (<750)'
        END AS tier,
        CASE WHEN t.amount >= 2000 THEN 1 WHEN t.amount >= 750 THEN 2 ELSE 3 END AS ord,
        t.amount
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
),
agg AS (
    SELECT tier, ord, COUNT(*) AS txns, ROUND(SUM(amount), 2) AS tpv_kes
    FROM tiers
    GROUP BY tier, ord
)
SELECT
    tier,
    txns,
    tpv_kes,
    LAG(tpv_kes) OVER (ORDER BY ord) AS prev_tier_tpv,
    ROUND(tpv_kes - LAG(tpv_kes) OVER (ORDER BY ord), 2) AS diff_kes
FROM agg
ORDER BY ord;
