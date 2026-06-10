-- Project: AI image/video product membership conversion and retention analysis
-- Product scenario: Wink-like AI video enhancer / Meitu-like AI feature
-- Data note: all tables are simulated event-level data for portfolio demonstration.

CREATE TABLE IF NOT EXISTS dim_users (
  user_id TEXT PRIMARY KEY,
  signup_date DATE,
  region TEXT,
  acquisition_channel TEXT,
  device_os TEXT,
  app_version TEXT,
  initial_segment TEXT
);

CREATE TABLE IF NOT EXISTS dim_features (
  feature_id TEXT PRIMARY KEY,
  product_area TEXT,
  feature_name TEXT,
  is_ai_feature INTEGER,
  member_only INTEGER,
  launch_date DATE
);

CREATE TABLE IF NOT EXISTS fact_events (
  event_id TEXT PRIMARY KEY,
  user_id TEXT,
  event_time DATETIME,
  event_date DATE,
  event_name TEXT,
  feature_id TEXT,
  session_id TEXT,
  region TEXT,
  device_os TEXT,
  app_version TEXT,
  event_value TEXT,
  result TEXT,
  source_screen TEXT
);

CREATE TABLE IF NOT EXISTS fact_orders (
  order_id TEXT PRIMARY KEY,
  user_id TEXT,
  order_time DATETIME,
  order_date DATE,
  plan_type TEXT,
  amount_cny REAL,
  pay_status TEXT,
  source_event_id TEXT
);

-- 01. Daily health monitor: DAU, new users, AI penetration, export rate, paid conversion.
SELECT
  e.event_date,
  COUNT(DISTINCT e.user_id) AS dau,
  COUNT(DISTINCT CASE WHEN u.signup_date = e.event_date THEN e.user_id END) AS new_users,
  ROUND(COUNT(DISTINCT CASE WHEN f.is_ai_feature = 1 AND e.event_name IN ('feature_select','ai_preview_success') THEN e.user_id END) * 1.0 / COUNT(DISTINCT e.user_id), 4) AS ai_usage_rate,
  ROUND(COUNT(DISTINCT CASE WHEN e.event_name = 'export_success' THEN e.user_id END) * 1.0 / NULLIF(COUNT(DISTINCT CASE WHEN e.event_name = 'video_import' THEN e.user_id END), 0), 4) AS export_success_rate,
  ROUND(COUNT(DISTINCT o.user_id) * 1.0 / NULLIF(COUNT(DISTINCT CASE WHEN e.event_name = 'paywall_view' THEN e.user_id END), 0), 4) AS paywall_paid_rate
FROM fact_events e
LEFT JOIN dim_users u ON e.user_id = u.user_id
LEFT JOIN dim_features f ON e.feature_id = f.feature_id
LEFT JOIN fact_orders o ON e.user_id = o.user_id AND e.event_date = o.order_date AND o.pay_status = 'paid'
GROUP BY e.event_date
ORDER BY e.event_date;

-- 02. New-user activation: does an AI feature improve first-day activation?
WITH first_day AS (
  SELECT
    u.user_id,
    u.signup_date,
    MAX(CASE WHEN f.is_ai_feature = 1 AND e.event_name = 'ai_preview_success' THEN 1 ELSE 0 END) AS used_ai_first_day,
    MAX(CASE WHEN e.event_name = 'export_success' THEN 1 ELSE 0 END) AS exported_first_day
  FROM dim_users u
  LEFT JOIN fact_events e ON u.user_id = e.user_id AND u.signup_date = e.event_date
  LEFT JOIN dim_features f ON e.feature_id = f.feature_id
  GROUP BY u.user_id, u.signup_date
)
SELECT used_ai_first_day, COUNT(*) AS new_users, ROUND(AVG(exported_first_day), 4) AS first_day_export_rate
FROM first_day
GROUP BY used_ai_first_day;

-- 03. AI feature funnel after launch.
WITH user_flags AS (
  SELECT
    user_id,
    MAX(CASE WHEN event_name = 'app_open' THEN 1 ELSE 0 END) AS app_open,
    MAX(CASE WHEN event_name = 'video_import' THEN 1 ELSE 0 END) AS video_import,
    MAX(CASE WHEN event_name = 'feature_select' THEN 1 ELSE 0 END) AS feature_select,
    MAX(CASE WHEN event_name = 'ai_preview_success' THEN 1 ELSE 0 END) AS ai_preview_success,
    MAX(CASE WHEN event_name = 'export_success' THEN 1 ELSE 0 END) AS export_success,
    MAX(CASE WHEN event_name = 'paywall_view' THEN 1 ELSE 0 END) AS paywall_view,
    MAX(CASE WHEN event_name = 'subscribe_success' THEN 1 ELSE 0 END) AS subscribe_success
  FROM fact_events
  WHERE event_date >= '2026-05-29'
  GROUP BY user_id
)
SELECT '01_app_open' AS step, SUM(app_open) AS users FROM user_flags UNION ALL
SELECT '02_video_import', SUM(video_import) FROM user_flags UNION ALL
SELECT '03_feature_select', SUM(feature_select) FROM user_flags UNION ALL
SELECT '04_ai_preview_success', SUM(ai_preview_success) FROM user_flags UNION ALL
SELECT '05_export_success', SUM(export_success) FROM user_flags UNION ALL
SELECT '06_paywall_view', SUM(paywall_view) FROM user_flags UNION ALL
SELECT '07_subscribe_success', SUM(subscribe_success) FROM user_flags;

-- 04. Membership conversion path: which source screen converts best?
SELECT
  e.source_screen,
  COUNT(DISTINCT e.user_id) AS paywall_users,
  COUNT(DISTINCT o.user_id) AS paid_users,
  ROUND(COUNT(DISTINCT o.user_id) * 1.0 / NULLIF(COUNT(DISTINCT e.user_id), 0), 4) AS paid_rate
FROM fact_events e
LEFT JOIN fact_orders o ON e.user_id = o.user_id AND e.event_date = o.order_date
WHERE e.event_name = 'paywall_view'
GROUP BY e.source_screen
ORDER BY paid_rate DESC;

-- 05. Segment comparison: creators vs students vs casual users.
SELECT
  u.initial_segment,
  COUNT(DISTINCT e.user_id) AS active_users,
  COUNT(DISTINCT CASE WHEN e.event_name = 'ai_preview_success' THEN e.user_id END) AS ai_preview_users,
  COUNT(DISTINCT o.user_id) AS paid_users,
  ROUND(COUNT(DISTINCT CASE WHEN e.event_name = 'ai_preview_success' THEN e.user_id END) * 1.0 / COUNT(DISTINCT e.user_id), 4) AS ai_penetration,
  ROUND(COUNT(DISTINCT o.user_id) * 1.0 / COUNT(DISTINCT e.user_id), 4) AS paid_rate
FROM dim_users u
JOIN fact_events e ON u.user_id = e.user_id
LEFT JOIN fact_orders o ON u.user_id = o.user_id AND o.order_date >= '2026-05-29'
WHERE e.event_date >= '2026-05-29'
GROUP BY u.initial_segment
ORDER BY paid_rate DESC;

-- 06. D1 and D7 retention by first-day AI usage.
WITH cohort AS (
  SELECT
    u.user_id,
    u.signup_date,
    MAX(CASE WHEN f.is_ai_feature = 1 AND e.event_name = 'ai_preview_success' THEN 1 ELSE 0 END) AS used_ai_first_day
  FROM dim_users u
  LEFT JOIN fact_events e ON u.user_id = e.user_id AND u.signup_date = e.event_date
  LEFT JOIN dim_features f ON e.feature_id = f.feature_id
  GROUP BY u.user_id, u.signup_date
),
retention AS (
  SELECT
    c.user_id,
    c.used_ai_first_day,
    MAX(CASE WHEN e.event_date = date(c.signup_date, '+1 day') THEN 1 ELSE 0 END) AS d1_retained,
    MAX(CASE WHEN e.event_date = date(c.signup_date, '+7 day') THEN 1 ELSE 0 END) AS d7_retained
  FROM cohort c
  LEFT JOIN fact_events e ON c.user_id = e.user_id
  GROUP BY c.user_id, c.used_ai_first_day
)
SELECT used_ai_first_day, COUNT(*) AS users, ROUND(AVG(d1_retained), 4) AS d1_retention, ROUND(AVG(d7_retained), 4) AS d7_retention
FROM retention
GROUP BY used_ai_first_day;

-- 07. Export stability anomaly monitor using a 3-day baseline.
WITH daily AS (
  SELECT
    event_date,
    COUNT(DISTINCT CASE WHEN event_name = 'video_import' THEN user_id END) AS import_users,
    COUNT(DISTINCT CASE WHEN event_name = 'export_success' THEN user_id END) AS export_users,
    COUNT(DISTINCT CASE WHEN event_name = 'export_success' THEN user_id END) * 1.0 /
      NULLIF(COUNT(DISTINCT CASE WHEN event_name = 'video_import' THEN user_id END), 0) AS export_success_rate
  FROM fact_events
  GROUP BY event_date
),
scored AS (
  SELECT d.*, AVG(export_success_rate) OVER (ORDER BY event_date ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING) AS baseline_rate
  FROM daily d
)
SELECT event_date, ROUND(export_success_rate, 4) AS export_success_rate, ROUND(baseline_rate, 4) AS baseline_rate,
  ROUND(export_success_rate - baseline_rate, 4) AS delta,
  CASE WHEN baseline_rate IS NOT NULL AND export_success_rate < baseline_rate - 0.08 THEN 'alert' ELSE 'normal' END AS alert_status
FROM scored
ORDER BY event_date;

-- 08. Data quality check: key event completeness and duplicate event IDs.
SELECT 'duplicate_event_id' AS check_name, COUNT(*) - COUNT(DISTINCT event_id) AS issue_count FROM fact_events
UNION ALL SELECT 'missing_user_id', COUNT(*) FROM fact_events WHERE user_id IS NULL OR user_id = ''
UNION ALL SELECT 'feature_event_missing_feature_id', COUNT(*) FROM fact_events WHERE event_name IN ('feature_select','ai_preview_start','ai_preview_success','export_success','paywall_view') AND (feature_id IS NULL OR feature_id = '');

-- 09. High-potential free users for operation targeting.
WITH behavior AS (
  SELECT e.user_id,
    COUNT(DISTINCT CASE WHEN e.event_name = 'ai_preview_success' THEN e.event_date END) AS ai_active_days,
    COUNT(DISTINCT CASE WHEN e.event_name = 'export_success' THEN e.event_date END) AS export_days,
    COUNT(DISTINCT CASE WHEN e.event_name = 'paywall_view' THEN e.event_date END) AS paywall_days
  FROM fact_events e
  WHERE e.event_date >= '2026-05-29'
  GROUP BY e.user_id
)
SELECT b.user_id, u.initial_segment, u.region, b.ai_active_days, b.export_days, b.paywall_days
FROM behavior b
JOIN dim_users u ON b.user_id = u.user_id
LEFT JOIN fact_orders o ON b.user_id = o.user_id
WHERE o.user_id IS NULL AND b.ai_active_days >= 2 AND b.export_days >= 1
ORDER BY b.ai_active_days DESC, b.export_days DESC
LIMIT 50;

-- 10. Revenue split by plan and region.
SELECT u.region, o.plan_type, COUNT(DISTINCT o.user_id) AS paid_users, SUM(o.amount_cny) AS revenue_cny, ROUND(AVG(o.amount_cny), 2) AS arppu
FROM fact_orders o
JOIN dim_users u ON o.user_id = u.user_id
WHERE o.pay_status = 'paid'
GROUP BY u.region, o.plan_type
ORDER BY revenue_cny DESC;

-- 11. Feature-level comparison: which AI function drives export and payment?
SELECT
  f.feature_name,
  COUNT(DISTINCT CASE WHEN e.event_name = 'feature_select' THEN e.user_id END) AS selected_users,
  COUNT(DISTINCT CASE WHEN e.event_name = 'export_success' THEN e.user_id END) AS export_users,
  COUNT(DISTINCT CASE WHEN e.event_name = 'subscribe_success' THEN e.user_id END) AS paid_users,
  ROUND(COUNT(DISTINCT CASE WHEN e.event_name = 'export_success' THEN e.user_id END) * 1.0 /
    NULLIF(COUNT(DISTINCT CASE WHEN e.event_name = 'feature_select' THEN e.user_id END), 0), 4) AS select_to_export_rate
FROM fact_events e
JOIN dim_features f ON e.feature_id = f.feature_id
GROUP BY f.feature_name
ORDER BY paid_users DESC, select_to_export_rate DESC;

-- 12. Weekly business review table for dashboard notes.
SELECT
  CASE WHEN event_date < '2026-05-29' THEN 'pre_launch' ELSE 'post_launch' END AS period,
  COUNT(DISTINCT user_id) AS active_users,
  COUNT(DISTINCT CASE WHEN event_name = 'ai_preview_success' THEN user_id END) AS ai_success_users,
  COUNT(DISTINCT CASE WHEN event_name = 'export_success' THEN user_id END) AS export_users,
  COUNT(DISTINCT CASE WHEN event_name = 'subscribe_success' THEN user_id END) AS paid_users
FROM fact_events
GROUP BY period;
