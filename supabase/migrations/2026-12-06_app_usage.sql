-- 2026-12-06 (user: "எது சிறந்ததோ அதை நீயே ஆட் பண்ணு"): app usage counts for the staff dashboard.
-- One row per app visit (session): platform, logged in or not, seconds, screens and categories seen.
-- No names / mobiles / PINs are stored; the device id is a random number made by the app.
create table if not exists public.gold_app_sessions (
  id bigserial primary key,
  day date not null default ((now() at time zone 'Asia/Kolkata')::date),
  at timestamptz not null default now(),
  device text not null,
  platform text not null check (platform in ('android','web','site','ios','other')),
  logged_in boolean not null default false,
  seconds int not null check (seconds between 0 and 7200),
  screens text[] not null default '{}',
  cats text[] not null default '{}'
);
create index if not exists gold_app_sessions_day_idx on public.gold_app_sessions (day);
alter table public.gold_app_sessions enable row level security;
-- no policies: nobody reads or writes the table directly; only the two functions below.

create or replace function public.gold_track(p jsonb)
returns void language plpgsql security definer set search_path to 'public' as $$
declare d text := left(coalesce(p->>'device',''), 40);
        pl text := coalesce(p->>'platform','other');
        s int := least(greatest(coalesce((p->>'seconds')::int, 0), 0), 7200);
        sc text[]; ca text[];
begin
  if length(d) < 8 then return; end if;
  if pl not in ('android','web','site','ios') then pl := 'other'; end if;
  -- flood guard: at most 60 visits per device per day
  if (select count(*) from public.gold_app_sessions where device = d and day = (now() at time zone 'Asia/Kolkata')::date) >= 60 then return; end if;
  select coalesce(array_agg(left(x, 30)), '{}') into sc from (select jsonb_array_elements_text(coalesce(p->'screens','[]'::jsonb)) x limit 20) t;
  select coalesce(array_agg(left(x, 30)), '{}') into ca from (select jsonb_array_elements_text(coalesce(p->'cats','[]'::jsonb)) x limit 20) t;
  insert into public.gold_app_sessions (device, platform, logged_in, seconds, screens, cats)
  values (d, pl, coalesce((p->>'logged_in')::boolean, false), s, sc, ca);
exception when others then return; -- never break the app over a usage count
end $$;
revoke all on function public.gold_track(jsonb) from public;
grant execute on function public.gold_track(jsonb) to anon, authenticated;

-- Staff dashboard numbers (owner / admin / manager / accounts).
create or replace function public.gold_usage(p_days int default 7)
returns jsonb language plpgsql stable security definer set search_path to 'public' as $$
declare n int := least(greatest(coalesce(p_days, 7), 1), 90);
        t date := (now() at time zone 'Asia/Kolkata')::date;
        r jsonb;
begin
  if not public.gold_can('audit.read') then return jsonb_build_object('ok', false, 'err', 'perm'); end if;
  with s as (select * from public.gold_app_sessions where day > t - n)
  select jsonb_build_object(
    'ok', true, 'days', n,
    'today', (select jsonb_build_object('devices', count(distinct device), 'visits', count(*),
               'logged', count(distinct device) filter (where logged_in)) from s where day = t),
    'total', (select jsonb_build_object('devices', count(distinct device), 'visits', count(*),
               'logged', count(distinct device) filter (where logged_in),
               'avg_sec', coalesce(round(avg(seconds) filter (where seconds >= 3)), 0)) from s),
    'daily', (select coalesce(jsonb_agg(jsonb_build_object('day', d, 'devices', c, 'visits', v) order by d), '[]')
               from (select day d, count(distinct device) c, count(*) v from s group by day) x),
    'screens', (select coalesce(jsonb_agg(jsonb_build_object('k', k, 'n', c) order by c desc), '[]')
               from (select k, count(*) c from s, unnest(screens) k group by k order by c desc limit 12) x),
    'cats', (select coalesce(jsonb_agg(jsonb_build_object('k', k, 'n', c) order by c desc), '[]')
               from (select k, count(*) c from s, unnest(cats) k group by k order by c desc limit 12) x),
    'hours', (select coalesce(jsonb_agg(jsonb_build_object('h', h, 'n', c) order by h), '[]')
               from (select extract(hour from at at time zone 'Asia/Kolkata')::int h, count(*) c from s group by 1) x),
    'platform', (select coalesce(jsonb_object_agg(platform, c), '{}')
               from (select platform, count(distinct device) c from s group by platform) x)
  ) into r;
  return r;
end $$;
revoke all on function public.gold_usage(int) from public, anon;
grant execute on function public.gold_usage(int) to authenticated;

