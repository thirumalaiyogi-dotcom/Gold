-- 2026-12-07: staff can fully remove TEST / unwanted customer accounts (people who joined to try, demo entries).
-- Safety: owner/admin only (cust.delete); refused when the customer has any real online (Cashfree production PAID) payment —
-- those must be closed with "பணம் திருப்பி" instead. A short log is kept of every removal.
create table if not exists public.gold_removed_log (
  id bigserial primary key,
  at timestamptz not null default now(),
  by_email text,
  name text,
  mobile_last4 text,
  scheme text,
  payments int,
  amount numeric,
  note text
);
alter table public.gold_removed_log enable row level security;
drop policy if exists removed_log_read on public.gold_removed_log;
create policy removed_log_read on public.gold_removed_log for select to authenticated using (public.gold_can('audit.read'));

create or replace function public.gold_purge_customer(p_id uuid, p_confirm text, p_note text default null)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare c record; n int; amt numeric; live int;
begin
  if not public.gold_can('cust.delete') then return jsonb_build_object('ok', false, 'err', 'perm'); end if;
  select * into c from public.gold_customers where id = p_id;
  if not found then return jsonb_build_object('ok', false, 'err', 'nf'); end if;
  if right(coalesce(c.mobile, ''), 4) <> trim(coalesce(p_confirm, '')) then return jsonb_build_object('ok', false, 'err', 'confirm'); end if;
  select count(*) into live from public.gold_pay_orders where customer_id = p_id::text and env = 'production' and status = 'PAID';
  if live > 0 then return jsonb_build_object('ok', false, 'err', 'live', 'live', live); end if;
  select count(*), coalesce(sum(amount), 0) into n, amt from public.gold_payments where customer_id = p_id;
  insert into public.gold_removed_log (by_email, name, mobile_last4, scheme, payments, amount, note)
  values (auth.jwt() ->> 'email', c.name, right(c.mobile, 4), c.scheme, n, amt, left(coalesce(p_note, ''), 300));
  update public.gold_customers set ref_by = null where ref_by = p_id;
  delete from public.gold_push_subs where customer_id = p_id::text;
  delete from public.gold_likes where customer_id = p_id;
  delete from public.gold_pay_orders where customer_id = p_id::text;
  delete from public.gold_requests where mobile = c.mobile;
  delete from public.gold_email_otp where mobile = c.mobile;
  delete from public.gold_otp_log where mobile = c.mobile;
  delete from public.gold_pin_lock where mobile = c.mobile;
  delete from public.gold_attempts where mobile in (c.mobile, 'act:' || c.mobile);
  delete from public.gold_customers where id = p_id; -- payments, chat, visits, history go with it
  return jsonb_build_object('ok', true, 'payments', n, 'amount', amt);
end $$;
revoke all on function public.gold_purge_customer(uuid, text, text) from public, anon;
grant execute on function public.gold_purge_customer(uuid, text, text) to authenticated;
