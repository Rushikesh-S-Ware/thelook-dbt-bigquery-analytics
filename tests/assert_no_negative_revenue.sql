-- Singular test: no row in the revenue mart may carry negative revenue.
-- Source data has no negative prices (verified), so this guards against
-- transformation bugs — e.g. a bad join fanning out refund logic, or a future
-- change subtracting returns twice. A singular test passes when it returns
-- zero rows; any rows returned ARE the failures.

select
    order_date,
    category,
    revenue
from {{ ref('mart_revenue_daily') }}
where revenue < 0
