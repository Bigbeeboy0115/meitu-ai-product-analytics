# Meitu AI Product Analytics

AI 影像产品会员转化与留存分析项目。项目以 AI 视频增强/影像增强类产品为分析场景，构造事件级埋点数据、用户维表、订单表和功能维表，使用 SQL 和可视化看板分析会员转化、功能使用、留存、分群和异常波动。

## Project Scope

- Build a simulated event-level analytics dataset for an AI image/video product.
- Define tracking events and a metric dictionary.
- Analyze activation, feature usage, membership conversion, retention, revenue, and segment differences.
- Provide SQL queries for common product analytics questions.
- Deliver a static dashboard prototype and portfolio-style analysis report.

## Repository Structure

```text
dashboard/
  index.html
  dashboard_data.json
  dashboard_preview.png
  meitu_ai_dashboard.xlsx
data/
  dim_users.csv
  dim_features.csv
  fact_events.csv
  fact_orders.csv
  dashboard_*.csv
docs/
  metric_dictionary.md
  tracking_plan.md
  portfolio.md
  portfolio_print.html
reports/
  insights_summary.md
sql/
  analysis_queries.sql
```

## Analysis Topics

- AI feature funnel and activation performance
- Trial-to-paid and paid membership conversion
- Retention by segment and feature usage
- Revenue contribution by user segment
- Feature-level usage depth and quality
- Dashboard monitoring and anomaly review

## Deliverables

- `sql/analysis_queries.sql`: SQL queries for product and membership analytics
- `dashboard/index.html`: static dashboard prototype
- `dashboard/meitu_ai_dashboard.xlsx`: Excel dashboard workbook
- `docs/tracking_plan.md`: event tracking plan
- `docs/metric_dictionary.md`: metric definitions
- `docs/portfolio.md` and `docs/portfolio_print.html`: analysis write-up
- `reports/insights_summary.md`: summarized findings

## Data Statement

This project uses public product context and self-generated simulated event data. It does not contain Meitu internal data and should be interpreted as a portfolio analytics simulation rather than a real business report.
