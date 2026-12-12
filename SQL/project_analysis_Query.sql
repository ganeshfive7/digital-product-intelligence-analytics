/*
PROJECT: Digital Product Intelligence & User Behaviour Analytics
DATABASE: product_analytics
PURPOSE: Portfolio SQL analysis queries for MySQL 8.x

HOW TO USE:
1. Open this file in MySQL Workbench.
2. Execute the complete script, or run one section at a time.
3. Review the result grids and use the results in your Power BI dashboard.

NOTE:
- Queries use only columns confirmed in the user's database schema.
- Revenue is calculated from successful transaction records.
- Cancellation rate below is defined as subscriptions with cancelled_at populated
  divided by all subscriptions. This is a cancellation rate, not necessarily
  a cohort-based customer churn rate.
*/

USE product_analytics;

-- =========================================================
-- 1. DATABASE OVERVIEW
-- =========================================================

-- 1.1 Total users
SELECT COUNT(*) AS total_users
FROM users;

-- 1.2 Total events
SELECT COUNT(*) AS total_events
FROM events;

-- 1.3 Total subscriptions
SELECT COUNT(*) AS total_subscriptions
FROM subscriptions;

-- 1.4 Total transactions
SELECT COUNT(*) AS total_transactions
FROM transactions;


-- =========================================================
-- 2. USER ANALYSIS
-- =========================================================

-- 2.1 Users by country
SELECT
    country,
    COUNT(*) AS total_users
FROM users
GROUP BY country
ORDER BY total_users DESC;

-- 2.2 Users by acquisition source
SELECT
    acquisition_source,
    COUNT(*) AS total_users
FROM users
GROUP BY acquisition_source
ORDER BY total_users DESC;

-- 2.3 Monthly user sign-ups
SELECT
    DATE_FORMAT(signup_date, '%Y-%m') AS signup_month,
    COUNT(*) AS new_users
FROM users
GROUP BY DATE_FORMAT(signup_date, '%Y-%m')
ORDER BY signup_month;


-- =========================================================
-- 3. EVENT / PRODUCT USAGE ANALYSIS
-- =========================================================

-- 3.1 Events by event name
SELECT
    event_name,
    COUNT(*) AS total_events
FROM events
GROUP BY event_name
ORDER BY total_events DESC;

-- 3.2 Events by device type
SELECT
    device_type,
    COUNT(*) AS total_events
FROM events
GROUP BY device_type
ORDER BY total_events DESC;

-- 3.3 Events by feature
SELECT
    feature_name,
    COUNT(*) AS total_events
FROM events
GROUP BY feature_name
ORDER BY total_events DESC;

-- 3.4 Monthly event activity
SELECT
    DATE_FORMAT(event_time, '%Y-%m') AS event_month,
    COUNT(*) AS total_events
FROM events
GROUP BY DATE_FORMAT(event_time, '%Y-%m')
ORDER BY event_month;

-- 3.5 Unique active users by month
SELECT
    DATE_FORMAT(event_time, '%Y-%m') AS activity_month,
    COUNT(DISTINCT user_id) AS active_users
FROM events
GROUP BY DATE_FORMAT(event_time, '%Y-%m')
ORDER BY activity_month;

-- 3.6 Events with missing session IDs
SELECT
    COUNT(*) AS events_without_session_id
FROM events
WHERE session_id IS NULL
   OR TRIM(session_id) = '';

-- 3.7 Event count by event name and device
SELECT
    event_name,
    device_type,
    COUNT(*) AS total_events
FROM events
GROUP BY event_name, device_type
ORDER BY event_name, total_events DESC;


-- =========================================================
-- 4. PAYMENT ANALYSIS
-- =========================================================

-- 4.1 Check the actual payment status values in the dataset
SELECT
    payment_status,
    COUNT(*) AS transaction_count
FROM transactions
GROUP BY payment_status
ORDER BY transaction_count DESC;

-- 4.2 Transaction count by payment status
SELECT
    LOWER(TRIM(payment_status)) AS payment_status,
    COUNT(*) AS transaction_count
FROM transactions
GROUP BY LOWER(TRIM(payment_status))
ORDER BY transaction_count DESC;

-- 4.3 Successful and failed payment counts
-- Assumes the dataset uses the values 'success' and 'failed'.
SELECT
    SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'success'
        THEN 1 ELSE 0 END) AS successful_payments,
    SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'failed'
        THEN 1 ELSE 0 END) AS failed_payments,
    COUNT(*) AS total_transactions
FROM transactions;

-- 4.4 Payment success rate and failure rate
SELECT
    ROUND(
        100.0 * SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'success'
            THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2
    ) AS payment_success_rate_pct,
    ROUND(
        100.0 * SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'failed'
            THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2
    ) AS payment_failure_rate_pct
FROM transactions;

-- 4.5 Payments by payment method
SELECT
    payment_method,
    COUNT(*) AS transaction_count,
    SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'success'
        THEN amount_inr ELSE 0 END) AS successful_revenue_inr
FROM transactions
GROUP BY payment_method
ORDER BY successful_revenue_inr DESC;

-- 4.6 Payments by payment type
SELECT
    payment_type,
    COUNT(*) AS transaction_count,
    SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'success'
        THEN amount_inr ELSE 0 END) AS successful_revenue_inr
FROM transactions
GROUP BY payment_type
ORDER BY successful_revenue_inr DESC;

-- 4.7 Monthly payment performance
SELECT
    DATE_FORMAT(payment_date, '%Y-%m') AS payment_month,
    COUNT(*) AS total_transactions,
    SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'success'
        THEN 1 ELSE 0 END) AS successful_payments,
    SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'failed'
        THEN 1 ELSE 0 END) AS failed_payments,
    SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'success'
        THEN amount_inr ELSE 0 END) AS revenue_inr
FROM transactions
GROUP BY DATE_FORMAT(payment_date, '%Y-%m')
ORDER BY payment_month;


-- =========================================================
-- 5. REVENUE ANALYSIS
-- =========================================================

-- 5.1 Total revenue from successful payments only
SELECT
    SUM(amount_inr) AS total_revenue_inr
FROM transactions
WHERE LOWER(TRIM(payment_status)) = 'success';

-- 5.2 Monthly revenue from successful payments
SELECT
    DATE_FORMAT(payment_date, '%Y-%m') AS revenue_month,
    SUM(amount_inr) AS monthly_revenue_inr
FROM transactions
WHERE LOWER(TRIM(payment_status)) = 'success'
GROUP BY DATE_FORMAT(payment_date, '%Y-%m')
ORDER BY revenue_month;

-- 5.3 Revenue by payment method
SELECT
    payment_method,
    SUM(amount_inr) AS revenue_inr
FROM transactions
WHERE LOWER(TRIM(payment_status)) = 'success'
GROUP BY payment_method
ORDER BY revenue_inr DESC;

-- 5.4 Revenue by subscription plan
SELECT
    s.plan,
    COUNT(t.transaction_id) AS successful_transactions,
    SUM(t.amount_inr) AS revenue_inr
FROM transactions AS t
JOIN subscriptions AS s
    ON t.subscription_id = s.subscription_id
WHERE LOWER(TRIM(t.payment_status)) = 'success'
GROUP BY s.plan
ORDER BY revenue_inr DESC;

-- 5.5 Revenue by country
SELECT
    u.country,
    SUM(t.amount_inr) AS revenue_inr,
    COUNT(t.transaction_id) AS successful_transactions
FROM transactions AS t
JOIN users AS u
    ON t.user_id = u.user_id
WHERE LOWER(TRIM(t.payment_status)) = 'success'
GROUP BY u.country
ORDER BY revenue_inr DESC;

-- 5.6 Average successful transaction value
SELECT
    ROUND(AVG(amount_inr), 2) AS average_transaction_value_inr
FROM transactions
WHERE LOWER(TRIM(payment_status)) = 'success';


-- =========================================================
-- 6. SUBSCRIPTION ANALYSIS
-- =========================================================

-- 6.1 Subscription counts by status
SELECT
    status,
    COUNT(*) AS subscription_count
FROM subscriptions
GROUP BY status
ORDER BY subscription_count DESC;

-- 6.2 Subscription counts by plan
SELECT
    plan,
    COUNT(*) AS subscription_count
FROM subscriptions
GROUP BY plan
ORDER BY subscription_count DESC;

-- 6.3 Active subscriptions by plan
SELECT
    plan,
    COUNT(*) AS active_subscriptions
FROM subscriptions
WHERE LOWER(TRIM(status)) = 'active'
GROUP BY plan
ORDER BY active_subscriptions DESC;

-- 6.4 Auto-renew preference
SELECT
    CASE
        WHEN auto_renew = 1 THEN 'Auto-renew ON'
        WHEN auto_renew = 0 THEN 'Auto-renew OFF'
        ELSE 'Unknown'
    END AS auto_renew_status,
    COUNT(*) AS subscription_count
FROM subscriptions
GROUP BY auto_renew
ORDER BY subscription_count DESC;

-- 6.5 Subscription cancellation count and cancellation rate
-- Cancellation rate = rows with cancelled_at populated / all subscriptions.
SELECT
    COUNT(*) AS total_subscriptions,
    SUM(CASE WHEN cancelled_at IS NOT NULL THEN 1 ELSE 0 END)
        AS cancelled_subscriptions,
    ROUND(
        100.0 * SUM(CASE WHEN cancelled_at IS NOT NULL THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0), 2
    ) AS cancellation_rate_pct
FROM subscriptions;

-- 6.6 Cancellation rate by plan
SELECT
    plan,
    COUNT(*) AS total_subscriptions,
    SUM(CASE WHEN cancelled_at IS NOT NULL THEN 1 ELSE 0 END)
        AS cancelled_subscriptions,
    ROUND(
        100.0 * SUM(CASE WHEN cancelled_at IS NOT NULL THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0), 2
    ) AS cancellation_rate_pct
FROM subscriptions
GROUP BY plan
ORDER BY cancellation_rate_pct DESC;

-- 6.7 Monthly cancellations
SELECT
    DATE_FORMAT(cancelled_at, '%Y-%m') AS cancellation_month,
    COUNT(*) AS cancelled_subscriptions
FROM subscriptions
WHERE cancelled_at IS NOT NULL
GROUP BY DATE_FORMAT(cancelled_at, '%Y-%m')
ORDER BY cancellation_month;

-- 6.8 Subscription revenue potential by plan
SELECT
    plan,
    COUNT(*) AS subscription_count,
    SUM(monthly_price_inr) AS monthly_price_total_inr
FROM subscriptions
GROUP BY plan
ORDER BY monthly_price_total_inr DESC;


-- =========================================================
-- 7. DATA QUALITY CHECKS
-- =========================================================

-- 7.1 Duplicate user IDs
SELECT
    user_id,
    COUNT(*) AS record_count
FROM users
GROUP BY user_id
HAVING COUNT(*) > 1;

-- 7.2 Duplicate event IDs
SELECT
    event_id,
    COUNT(*) AS record_count
FROM events
GROUP BY event_id
HAVING COUNT(*) > 1;

-- 7.3 Duplicate transaction IDs
SELECT
    transaction_id,
    COUNT(*) AS record_count
FROM transactions
GROUP BY transaction_id
HAVING COUNT(*) > 1;

-- 7.4 Events with missing user IDs
SELECT COUNT(*) AS events_with_missing_user_id
FROM events
WHERE user_id IS NULL
   OR TRIM(user_id) = '';

-- 7.5 Transactions with missing subscription IDs
SELECT COUNT(*) AS transactions_with_missing_subscription_id
FROM transactions
WHERE subscription_id IS NULL
   OR TRIM(subscription_id) = '';

-- 7.6 Subscriptions with missing cancellation dates
SELECT COUNT(*) AS subscriptions_without_cancellation_date
FROM subscriptions
WHERE cancelled_at IS NULL;

-- 7.7 Transactions not matched to a subscription
SELECT COUNT(*) AS unmatched_subscription_transactions
FROM transactions AS t
LEFT JOIN subscriptions AS s
    ON t.subscription_id = s.subscription_id
WHERE s.subscription_id IS NULL;


-- =========================================================
-- 8. KEY PROJECT KPI SUMMARY
-- =========================================================

SELECT
    (SELECT COUNT(*) FROM users) AS total_users,
    (SELECT COUNT(*) FROM events) AS total_events,
    (SELECT COUNT(*) FROM subscriptions) AS total_subscriptions,
    (SELECT COUNT(*) FROM transactions) AS total_transactions,
    (SELECT COUNT(*)
     FROM transactions
     WHERE LOWER(TRIM(payment_status)) = 'success')
        AS successful_payments,
    (SELECT COALESCE(SUM(amount_inr), 0)
     FROM transactions
     WHERE LOWER(TRIM(payment_status)) = 'success')
        AS total_revenue_inr,
    (SELECT ROUND(
        100.0 * SUM(CASE WHEN LOWER(TRIM(payment_status)) = 'success'
            THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2
     )
     FROM transactions) AS payment_success_rate_pct,
    (SELECT ROUND(
        100.0 * SUM(CASE WHEN cancelled_at IS NOT NULL
            THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2
     )
     FROM subscriptions) AS subscription_cancellation_rate_pct;

-- END OF PROJECT SQL ANALYSIS
