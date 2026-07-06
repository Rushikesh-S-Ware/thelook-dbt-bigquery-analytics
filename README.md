# theLook eCommerce — dbt + BigQuery Analytics

An end-to-end analytics-engineering project that transforms raw retail data into a
tested, documented **star schema** and a BI-ready revenue mart — built with **dbt Core**
on **Google BigQuery**, modeled after a Shopify/ShipHero-style eCommerce stack.

> Source data: [`bigquery-public-data.thelook_ecommerce`](https://console.cloud.google.com/marketplace/product/bigquery-public-data/thelook-ecommerce)
> — a synthetic online fashion retailer (customers, orders, order items, products, inventory).

---

## Architecture

```
 Sources (BigQuery public data)        Staging (views)              Intermediate (view)        Marts (tables)
 ┌───────────────────────────┐         ┌────────────────────┐       ┌──────────────────────┐   ┌────────────────────┐
 │ thelook_ecommerce.orders  │ ──────▶ │ stg_..__orders     │ ─┐    │                      │   │ dim_customers      │
 │ thelook_ecommerce.order_.. │ ──────▶ │ stg_..__order_items│  ├──▶ │ int_order_items_     │──▶│ dim_products       │
 │ thelook_ecommerce.products│ ──────▶ │ stg_..__products   │  │    │   enriched           │   │ dim_dates          │
 │ thelook_ecommerce.users   │ ──────▶ │ stg_..__users      │ ─┘    │ (line-item grain)    │   │ fct_orders (incr.) │
 │ thelook_ecommerce.invent..│ ──────▶ │ stg_..__inventory..│       └──────────────────────┘   │ mart_revenue_daily │
 └───────────────────────────┘         └──────────┬─────────┘                                   └─────────┬──────────┘
                                                  │                                                       │
                                                  └────────────▶ products_snapshot (SCD Type-2) ◀─────────┘
```

![dbt lineage DAG](docs_images/lineage_dag.png)

Layered following dbt's recommended project structure:

| Layer | Materialization | Responsibility |
|-------|-----------------|----------------|
| **Staging** | view | 1:1 with each source — rename, cast, trim, standardize casing. No joins, no logic. |
| **Intermediate** | view | One enriched line-item grain (`order_items` ⨝ `orders` ⨝ `products` ⨝ `users`). |
| **Marts** | table | Star schema (`dim_*` + `fct_orders`) and a BI aggregate (`mart_revenue_daily`). |
| **Snapshot** | table | SCD Type-2 history of product prices/costs. |

---

## Why this dataset

theLook eCommerce mirrors a real online-retail stack — customers, orders, SKUs, and
fulfillment — the same shape as Shopify + a WMS like ShipHero. That makes it a realistic
canvas for the analytics-engineering patterns retail data teams actually use: revenue
recognition rules (excluding cancellations/returns), a product-cost margin model, an
order-item fact table, and price-history tracking via snapshots.

---

## dbt features demonstrated

- **Sources + freshness** — all 7 tables declared; freshness thresholds (warn 24h / error 7d) on `orders` and `order_items`.
- **Layered modeling** — staging → intermediate → marts, with a clean grain at each step.
- **Star schema** — `fct_orders` (order-item grain) with FKs to `dim_customers`, `dim_products`, `dim_dates`.
- **Date spine** — `dim_dates` built with `dbt_utils.date_spine`.
- **Incremental model** — `fct_orders` uses `incremental_strategy='merge'` with a 3-day lookback and a `current_date()`-capped watermark (theLook pre-generates future-dated orders).
- **SCD Type-2 snapshot** — `products_snapshot`, `strategy='check'` on `retail_price` and `cost`.
- **Testing** — 50 data tests: `unique` / `not_null` on all PKs, `relationships` from every fact FK to its dim, `accepted_values` on status columns, a composite-key uniqueness test on the mart, and a **custom singular test** (`assert_no_negative_revenue`).
- **Docs & lineage** — `description:` on models/columns; full DAG via `dbt docs`.

Full `dbt build`: **65 nodes, PASS=65, ERROR=0.**

---

## Business questions answered

> Numbers captured **2026-07-06** from the built marts. theLook regenerates continuously,
> so re-running shifts these. "Net revenue" excludes `cancelled` and `returned` line items
> and future-dated orders. Mart covers orders from **2019-01-24** to **2026-07-06**;
> total net revenue **$8.08M** across **135,492 units**.

**1. Which product categories drive the most revenue?** Outerwear leads on revenue despite
mid-pack volume — a high price point — while high-volume categories like Intimates sell more
units but rank lower on revenue.

| Category | Net revenue | Units |
|----------|------------:|------:|
| Outerwear & Coats | $1,000,782 | 6,764 |
| Jeans | $918,398 | 9,378 |
| Sweaters | $632,473 | 8,444 |
| Suits & Sport Coats | $498,647 | 3,846 |
| Fashion Hoodies & Sweatshirts | $480,235 | 8,809 |

**2. What are the top products by revenue?** The leaders are premium outerwear and
branded activewear (North Face, Diesel, Canada Goose, Jordan) — e.g. *The North Face
Freedom Mens Ski Pants* and *Diesel Men's Lophophora Leather Jacket*, each ~$9K.
(See `mart_top_products`.)

| Product | Category | Net revenue | Units |
|---------|----------|------------:|------:|
| The North Face Freedom Mens Ski Pants 2013 | Outerwear & Coats | $9,030 | 10 |
| JORDAN DURASHEEN SHORT MENS 404309-109 | Active | $9,030 | 10 |
| Diesel Men's Lophophora Leather Jacket | Outerwear & Coats | $8,980 | 10 |

**3. How is revenue trending, and is growth from bigger baskets or more orders?**
Monthly net revenue grows steadily — from **$180K (2025-07)** to **$459K (2026-06)**,
roughly 2.5× over twelve months. But **average order value is flat at ~$86** every year
(2019: $87.57 → 2026: $85.69), so growth comes from **order volume, not basket size** —
a distinction that matters for where a retailer invests (acquisition vs. AOV lift).

**4. How large and active is the customer base?**

| Metric | Value |
|--------|------:|
| Total customers | 100,000 |
| Customers with ≥1 order | 79,995 |
| Active (ordered in last 90 days) | 16,677 |
| Avg orders per customer | 1.25 |

The exact SQL is in [`analyses/example_insights.sql`](analyses/example_insights.sql).

---

## Dashboard

Built in Looker Studio on `mart_revenue_daily`, `mart_orders_daily`, and `mart_top_products`:

![Revenue dashboard](docs_images/dashboard.png)

- Revenue trend over time (monthly)
- Revenue by category
- Average order value trend
- Top products by revenue

---

## Run it end-to-end

**Prerequisites:** a Google Cloud project with the BigQuery API enabled, and a dataset
`dbt_thelook` in the **US** multi-region (must match the public dataset's region).

```bash
# 1. Environment
python -m venv .venv
source .venv/bin/activate          # Windows: .\.venv\Scripts\Activate.ps1
pip install dbt-bigquery

# 2. Auth (OAuth via gcloud)
gcloud auth application-default login

# 3. Configure the connection
cp profiles.example.yml ~/.dbt/profiles.yml   # then set your GCP project id

# 4. Build everything (models + tests + snapshot)
dbt deps
dbt debug          # confirm "Connection test: OK"
dbt build          # 57 nodes, all green

# 5. Docs + lineage
dbt docs generate
dbt docs serve
```

---

## Project structure

```
models/
  staging/        _thelook__sources.yml, _thelook__models.yml, 5 stg_ views
  intermediate/   int_order_items_enriched.sql
  marts/          dim_customers, dim_products, dim_dates, fct_orders,
                  mart_revenue_daily, mart_orders_daily, mart_top_products
snapshots/        products_snapshot.sql        (SCD Type-2)
tests/            assert_no_negative_revenue.sql (custom singular test)
analyses/         example_insights.sql
```

## Stack

dbt Core 1.11 · dbt-bigquery · dbt_utils · Google BigQuery · Looker Studio
