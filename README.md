# BBH — Reporting Data Warehouse

**Platform:** Azure SQL Database 

This warehouse ingests project, timesheet, sold time, and user data from different sources and serves it through a clean gold layer for reporting and analysis. 
All BI reports and Excel analysis should connect exclusively to the `gold` schema.

---

## Quick start for analysts

1. Connect Power BI or Excel to `sqldb-bbhpro` on `mpbbheuwserver.database.windows.net`
2. Use Import mode — data refreshes hourly
3. Only query the `gold` schema — never connect to `brz`, `slv`, `stg`, or `ctl`
4. Start with the marts for aggregated reporting, or the fact tables for row-level analysis

---

## Gold schema object inventory

The gold layer contains four types of object. Each is described below.

---

### Dimensions

Dimensions are reference tables used for filtering, grouping, and labelling. Join fact tables and marts to dimensions using surrogate key columns (`_sk`).

#### `dim_date`
**Grain:** One row per calendar day

| Column | Type | Description |
|---|---|---|
| `date_sk` | INT | Surrogate key — join key for `fact_timesheet_entry.date_sk` |
| `date_dt` | DATE | The calendar date |
| `year_number` | INT | Calendar year |
| `month_number` | INT | Calendar month (1–12) |
| `month_name` | NVARCHAR | Month name e.g. January |
| `month_short_name` | NVARCHAR | Short month name e.g. Jan |
| `quarter_number` | INT | Calendar quarter (1–4) |
| `week_number` | INT | ISO week number |
| `year_month_label` | NVARCHAR | YYYY-MM format e.g. 2025-01 — use for axis labels |
| `uk_financial_year` | INT | UK financial year (April start) |
| `uk_financial_quarter` | INT | UK financial quarter |
| `uk_financial_month` | INT | UK financial month (April = 1) |
| `is_weekday_flag` | TINYINT | 1 = weekday, 0 = weekend |
| `is_working_day_flag` | TINYINT | 1 = working day (excludes England bank holidays), 0 = non-working |

---

#### `dim_date_month`
**Grain:** One row per calendar month — use this to join monthly marts

| Column | Type | Description |
|---|---|---|
| `year_month_sk` | INT | Surrogate key — YYYYMM integer e.g. 202501. Join key for all monthly marts |
| `year_number` | INT | Calendar year |
| `month_number` | INT | Calendar month |
| `month_name` | NVARCHAR | Month name |
| `month_short_name` | NVARCHAR | Short month name |
| `quarter_number` | INT | Calendar quarter |
| `year_month_label` | NVARCHAR | YYYY-MM label for axis display |
| `uk_financial_year` | INT | UK financial year |
| `uk_financial_quarter` | INT | UK financial quarter |
| `uk_financial_month` | INT | UK financial month |
| `working_days_qty` | INT | Number of working days in this month (excludes bank holidays) |

---

#### `dim_project`
**Grain:** One row per project (Type 1 — always reflects current state)

| Column | Type | Description |
|---|---|---|
| `project_sk` | INT | Surrogate key |
| `project_nk` | NVARCHAR | Planview project ID |
| `project_name` | NVARCHAR | Project name |
| `parent_project_nk` | NVARCHAR | Parent project natural key |
| `parent_project_name` | NVARCHAR | Parent project name — use for programme-level grouping |
| `parent_project_sk` | INT | Parent project surrogate key — self-referential |
| `client_sk` | INT | FK to `dim_client` |
| `primary_customer_name` | NVARCHAR | Raw Planview customer name |
| `project_manager_user_sk` | INT | FK to `dim_user` — the project manager |
| `project_manager_display_name` | NVARCHAR | Project manager name |
| `project_status_code` | NVARCHAR | Current project status |
| `project_type_code` | NVARCHAR | Project type |
| `start_dt` | DATE | Project start date |
| `due_dt` | DATE | Project due date |
| `billable_flag` | BIT | 1 = billable project |
| `active_flag` | BIT | 1 = active project |

---

#### `dim_client`
**Grain:** One row per client entity

| Column | Type | Description |
|---|---|---|
| `client_sk` | INT | Surrogate key |
| `client_nk` | NVARCHAR | Parent client group name use for group-level reporting |
| `client_name` | NVARCHAR | Specific client entity - use for entity-level reporting |
| `business_line_code` | NVARCHAR | Business line: CORE, HLTH, BSS, LEAD, SHARED, STUDIO |

> **Note:** `client_nk` is the parent group and `client_name` is the specific entity. To report at group level, use `client_nk`. To report at entity level, use `client_name`.

---

#### `dim_department`
**Grain:** One row per department

| Column | Type | Description |
|---|---|---|
| `department_sk` | INT | Surrogate key |
| `department_nk` | NVARCHAR | Natural key — format `BUSINESS_LINE\|Sub Department` e.g. `CORE\|Creative` |
| `department_display_name` | NVARCHAR | Human-readable department label for reports |
| `sub_department_name` | NVARCHAR | Functional department name e.g. Creative, Strategy, Design |
| `business_line_code` | NVARCHAR | Business line: CORE, HLTH, BSS, LEAD, SHARED, STUDIO |

---

#### `dim_user` and `vw_user_current`
**Grain:** One row per user per version (SCD2 — multiple rows per person over time)

> **Important:** Always use `vw_user_current` for reporting. Using `dim_user` directly without filtering to `is_current_flag = 1` will produce duplicate rows.

| Column | Type | Description |
|---|---|---|
| `user_sk` | INT | Surrogate key |
| `display_name` | NVARCHAR | Person's full name |
| `altair_code` | NVARCHAR | Finance system identifier |
| `job_title_name` | NVARCHAR | Job title |
| `discipline_role` | NVARCHAR | Planview discipline role |
| `department_sk` | INT | FK to `dim_department` |
| `department_name` | NVARCHAR | Department name |
| `manager_user_sk` | INT | FK to `dim_user` — the person's manager |
| `direct_manager_name` | NVARCHAR | Manager's name |
| `contract_status` | NVARCHAR | Employment type e.g. PERM, FREELANCE |
| `is_active_flag` | BIT | 1 = currently active employee |
| `effective_start_ts` | DATETIME2 | When this version of the user record became active |
| `effective_end_ts` | DATETIME2 | When this version was superseded |

---

#### `dim_business_line`
**Grain:** One row per business line

| Column | Description |
|---|---|
| `business_line_code` | CORE, HLTH, BSS, LEAD, SHARED, STUDIO |
| `business_line_name` | Full business line name |

---

### Facts

Fact tables contain one row per business event at the most atomic level. Use these for row-level analysis, custom aggregations, or when the pre-built marts do not have the exact grain you need.

---

#### `fact_timesheet_entry`
**Grain:** One row per timesheet entry per day

| Column | Type | Description |
|---|---|---|
| `timesheet_entry_nk` | NVARCHAR | Source system identifier |
| `project_sk` | INT | FK to `dim_project` |
| `user_sk` | INT | FK to `dim_user` |
| `department_sk` | INT | FK to `dim_department` — resolved from user's department |
| `date_sk` | INT | FK to `dim_date` |
| `reported_dt` | DATE | Date the time was logged |
| `hours_qty` | DECIMAL | Hours logged — **primary additive measure** |
| `burnt_fee_amt` | DECIMAL | Fee value of hours worked (hours × billing rate) — **additive** |
| `billing_rate_amt` | DECIMAL | Rate per hour — **non-additive, do not sum** |
| `work_item_id` | NVARCHAR | Planview task identifier |
| `work_item_name` | NVARCHAR | Task name |

> **Note:** `billing_rate_amt` is a rate — summing it produces a meaningless number. Use `burnt_fee_amt` for fee totals.

---

#### `fact_sold_time`
**Grain:** One row per sold time allocation (resource planned on a project)

| Column | Type | Description |
|---|---|---|
| `sold_time_nk` | NVARCHAR | Source system identifier |
| `project_sk` | INT | FK to `dim_project` |
| `user_sk` | INT | FK to `dim_user` — the assigned resource (NULL for placeholder roles) |
| `department_sk` | INT | FK to `dim_department` |
| `client_sk` | INT | FK to `dim_client` |
| `sold_hours_qty` | DECIMAL | Hours planned and sold — **additive** |
| `sold_revenue_amt` | DECIMAL | Revenue value of sold hours — **additive** |
| `burnt_fee_amt` | DECIMAL | Planned fee at sold rates — **additive** |
| `sold_job_title` | NVARCHAR | Role the resource was sold as |
| `task_name` | NVARCHAR | Task or deliverable name |

> **Note:** Sold time has no date column — it represents a total allocation against a project, not a specific day. Monthly phasing is handled in `mart_project_monthly` using a working-day proportional distribution.

---

### Marts

Marts are pre-aggregated tables built by the ETL pipeline. They are the recommended starting point for Power BI and Excel reporting. All marts rebuild on every pipeline run.

---

#### `mart_project_current`
**Grain:** One row per project — current snapshot totals

Use this for: project health dashboards, overrun tracking, portfolio views.

| Column | Description |
|---|---|
| `project_sk` | FK to `dim_project` |
| `project_nk` | Planview project ID |
| `project_name` | Project name |
| `client_name` | Client name |
| `project_manager_name` | Project manager |
| `project_status_code` | Current status |
| `start_dt` / `due_dt` | Project dates |
| `billable_flag` / `active_flag` | Project flags |
| `total_sold_hours_qty` | Total hours sold for this project |
| `total_sold_revenue_amt` | Total revenue sold |
| `total_burnt_fee_amt` | Total planned fee (from sold time) |
| `total_timesheet_hours_qty` | Total actual hours logged |
| `hours_variance_qty` | Sold hours minus actual hours — positive means hours remaining |
| `pct_sold_hours_consumed` | Percentage of sold hours used — above 100% means overrun |

---

#### `mart_project_department`
**Grain:** One row per project per department

Use this for: comparing sold vs actual hours at department level within a project.

| Column | Description |
|---|---|
| `project_sk` | FK to `dim_project` |
| `department_sk` | FK to `dim_department` |
| `sold_hours_qty` | Hours sold for this department on this project |
| `sold_revenue_amt` | Revenue sold |
| `sold_burnt_fee_amt` | Planned fee from sold time |
| `timesheet_hours_qty` | Actual hours logged |
| `timesheet_burnt_fee_amt` | Actual fee from timesheets |
| `hours_variance_qty` | Sold minus actual — positive means hours remaining |
| `pct_hours_consumed` | Percentage of sold hours consumed |
| `revenue_variance_amt` | Sold revenue minus actual burnt fee — positive means margin remaining |

---

#### `mart_project_monthly`
**Grain:** One row per project per department per month

Use this for: monthly trend reporting, sold vs actual by month and department, phased revenue.

> Sold hours are distributed across months using a working-day proportional method — the proportion each month receives is based on how many working days of the project fall in that month.

| Column | Description |
|---|---|
| `project_sk` | FK to `dim_project` |
| `department_sk` | FK to `dim_department` |
| `year_month_sk` | FK to `dim_date_month` — use for month-level joins |
| `year_number` | Calendar year |
| `month_number` | Calendar month |
| `month_name` | Month name |
| `uk_financial_month` | UK financial month |
| `sold_hours_qty` | Distributed sold hours for this month |
| `sold_revenue_amt` | Distributed sold revenue for this month |
| `timesheet_hours_qty` | Actual hours logged in this month |
| `burnt_fee_amt` | Actual fee burnt in this month |

---

#### `mart_client_monthly`
**Grain:** One row per client per month

Use this for: client profitability by month, revenue tracking by client group.

| Column | Description |
|---|---|
| `client_sk` | FK to `dim_client` |
| `year_month_sk` | FK to `dim_date_month` |
| `year_number` / `month_number` / `month_name` | Time attributes |
| `uk_financial_month` | UK financial month |
| `sold_hours_qty` | Total sold hours for this client this month |
| `sold_revenue_amt` | Total sold revenue |
| `timesheet_hours_qty` | Total actual hours |
| `timesheet_burnt_fee_amt` | Total actual fee |
| `hours_variance_qty` | Sold minus actual |
| `revenue_variance_amt` | Sold revenue minus actual burnt fee |
| `pct_hours_consumed` | Percentage of sold hours consumed |
| `project_count` | Number of active projects contributing |

---

#### `mart_department_monthly`
**Grain:** One row per department per month

Use this for: department capacity planning, headcount utilisation, comparing departments across months.

| Column | Description |
|---|---|
| `department_sk` | FK to `dim_department` |
| `year_month_sk` | FK to `dim_date_month` |
| `year_number` / `month_number` / `month_name` | Time attributes |
| `uk_financial_month` | UK financial month |
| `sold_hours_qty` | Total sold hours for this department this month |
| `sold_revenue_amt` | Total sold revenue |
| `timesheet_hours_qty` | Total actual hours logged |
| `timesheet_burnt_fee_amt` | Total actual fee |
| `hours_variance_qty` | Sold minus actual |
| `revenue_variance_amt` | Sold revenue minus actual fee |
| `pct_hours_consumed` | Percentage of sold hours consumed |
| `project_count` | Number of projects this department contributed to |
| `active_user_count` | Number of distinct people who logged time |

---

### Views

Views are used primarily for Excel reporting and ad-hoc SQL analysis. In Power BI, prefer marts and dimensions with defined relationships over views.

| View | Purpose |
|---|---|
| `vw_user_current` | Pre-filtered `dim_user` showing only current user versions. Always use this instead of `dim_user` directly to prevent duplicate rows from SCD2 history. |
| `vw_timesheet_detail` | Fully denormalised timesheet entries — one row per entry with all dimension attributes resolved. Ideal for Excel pivot tables. |
| `vw_project_department_sold` | Sold vs actual hours by project, department, and job title. Use for Excel job-title-level analysis. |

---

## Relationship map

```
dim_date_month ──────────────────────── mart_project_monthly
                                         mart_client_monthly
                                         mart_department_monthly

dim_client ──── dim_project ──────────── mart_project_current
                     │                   mart_project_monthly
                     │                   mart_project_department
                     │
              dim_department ──────────── mart_project_monthly
                                          mart_project_department
                                          mart_department_monthly

vw_user_current ──────────────────────── fact_timesheet_entry
dim_date ─────────────────────────────── fact_timesheet_entry
```

---

## Power BI recommended setup

| Object | Mode | Notes |
|---|---|---|
| `dim_date` | Import | Use for day-level date filtering |
| `dim_date_month` | Import | Use for month-level joins to all monthly marts |
| `dim_project` | Import | Core project dimension |
| `dim_client` | Import | Client group and entity |
| `dim_department` | Import | Department and business line |
| `vw_user_current` | Import | Current users only — do not import full `dim_user` |
| `dim_business_line` | Import | Business line reference |
| `fact_timesheet_entry` | Import | For row-level timesheet analysis |
| `fact_sold_time` | Import | For row-level sold time analysis |
| `mart_project_current` | Import | Project health overview |
| `mart_project_department` | Import | Project × department totals |
| `mart_project_monthly` | Import | Monthly phased sold vs actual |
| `mart_client_monthly` | Import | Client profitability by month |
| `mart_department_monthly` | Import | Department capacity by month |

---

## Column naming conventions

| Suffix | Meaning | Example |
|---|---|---|
| `_sk` | Surrogate key — join key between tables | `project_sk` |
| `_nk` | Natural key — source system identifier | `project_nk` |
| `_amt` | Monetary amount — additive | `sold_revenue_amt` |
| `_qty` | Quantity — additive | `hours_qty` |
| `_dt` | Date | `reported_dt` |
| `_ts` | Timestamp | `created_ts` |
| `_flag` | Boolean indicator (0 or 1) | `is_active_flag` |
| `_code` | Short code value | `business_line_code` |
| `_name` | Display name | `department_display_name` |
| `_pct` | Percentage | `pct_hours_consumed` |

---

## Support

---
