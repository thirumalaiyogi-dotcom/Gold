drop index if exists public.gold_payments_customer_idx;
drop index if exists public.gold_customers_ref_by_idx;
drop index if exists public.gold_likes_customer_idx;
grant execute on function public.gold_close_cleanup() to anon, authenticated;
grant execute on function public.is_gold_staff() to anon;
