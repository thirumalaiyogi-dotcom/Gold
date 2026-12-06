-- 2026-12-06 launch check: indexes for 10,000+ customers, and tidy two functions the security advisor flagged.
create index if not exists gold_payments_customer_idx on public.gold_payments (customer_id, paid_on);
create index if not exists gold_customers_ref_by_idx on public.gold_customers (ref_by);
create index if not exists gold_likes_customer_idx on public.gold_likes (customer_id);
-- trigger-only function: nobody needs to call it through the API
revoke execute on function public.gold_close_cleanup() from public, anon, authenticated;
-- staff check is only meaningful for signed-in staff
revoke execute on function public.is_gold_staff() from anon;
