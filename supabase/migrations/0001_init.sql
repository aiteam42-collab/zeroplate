-- =====================================================================
-- ZeroPlate — initial schema (Phase 1 target, reviewed in Phase 0)
-- Money: integer paise everywhere. Time: app_now() everywhere.
-- =====================================================================

create extension if not exists postgis;
create extension if not exists pg_cron;
create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------
create type user_role        as enum ('vendor','customer','charity','admin');
create type vendor_type      as enum ('bakery','restaurant','cafe','sweet_shop','cloud_kitchen');
create type perish_class     as enum ('A','B','C','D');
create type listing_kind     as enum ('item','surprise_bag');
create type listing_status   as enum ('draft','live','sold_out','donation','closed','expired');
create type listing_source   as enum ('manual','forecast','photo_ai','voice_ai');
create type reservation_status as enum ('held','paid','ready','on_the_way','picked_up','cancelled','expired','no_show');
create type claim_status     as enum ('claimed','picked_up','delivered','cancelled');

-- ---------------------------------------------------------------------
-- Settings + simulated clock
-- ---------------------------------------------------------------------
create table app_settings (
  key   text primary key,
  value jsonb not null
);
insert into app_settings(key, value) values
  ('sim_offset_minutes', '0'::jsonb),
  ('demo_mode', 'true'::jsonb);

-- Single source of truth for "now" (server, DB and UI all read this).
create or replace function app_now() returns timestamptz
language sql stable as $$
  select now() + make_interval(mins => coalesce(
    (select (value)::text::int from app_settings where key = 'sim_offset_minutes'), 0));
$$;

-- ---------------------------------------------------------------------
-- Core tables
-- ---------------------------------------------------------------------
create table profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  role        user_role not null default 'customer',
  full_name   text,
  phone       text,
  avatar_url  text,
  veg_only    boolean not null default false,
  lang        text not null default 'en' check (lang in ('en','hi')),
  referral_code text unique default substr(md5(gen_random_uuid()::text), 1, 8),
  referred_by text,
  created_at  timestamptz not null default now()
);

create table vendors (
  id            uuid primary key default gen_random_uuid(),
  owner_id      uuid not null unique references profiles(id) on delete cascade,
  name          text not null,
  type          vendor_type not null,
  description   text,
  address       text not null,
  neighbourhood text not null,
  location      geography(Point, 4326) not null,
  opening_time  time not null,
  closing_time  time not null,
  fssai_license_no text,
  logo_url      text,
  cover_url     text,
  commission_pct            numeric(5,2) not null default 10 check (commission_pct >= 0 and commission_pct < 50),
  packaging_cost_paise      int not null default 500 check (packaging_cost_paise >= 0),
  min_margin_pct            numeric(5,2) not null default 15 check (min_margin_pct > 0),
  min_customer_discount_pct numeric(5,2) not null default 20 check (min_customer_discount_pct between 0 and 90),
  verified      boolean not null default false,
  rating_avg    numeric(3,2) not null default 0,
  rating_count  int not null default 0,
  onboarded     boolean not null default false,
  created_at    timestamptz not null default now()
);
create index on vendors using gist(location);

create table menu_items (
  id          uuid primary key default gen_random_uuid(),
  vendor_id   uuid not null references vendors(id) on delete cascade,
  name        text not null,
  category    text not null,
  veg         boolean not null default true,
  allergens   text[] not null default '{}',
  unit_cost_paise int not null check (unit_cost_paise > 0),
  mrp_paise       int not null check (mrp_paise > 0),
  perishability_class perish_class not null default 'B',
  avg_weight_g int not null default 100,          -- for kg-rescued impact
  image_url   text,
  active      boolean not null default true,
  unique (vendor_id, name)
);

create table daily_logs (
  id        uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references vendors(id) on delete cascade,
  item_id   uuid not null references menu_items(id) on delete cascade,
  date      date not null,
  produced_qty        int not null check (produced_qty >= 0),
  sold_full_price_qty int not null check (sold_full_price_qty >= 0),
  rescued_qty int not null default 0 check (rescued_qty >= 0),
  donated_qty int not null default 0 check (donated_qty >= 0),
  wasted_qty  int not null default 0 check (wasted_qty >= 0),
  weather_rain_mm  numeric(6,2),
  weather_max_temp numeric(5,2),
  is_holiday boolean not null default false,
  notes text,
  unique (vendor_id, item_id, date),
  check (sold_full_price_qty + rescued_qty + donated_qty + wasted_qty <= produced_qty)
);

create table forecasts (
  id        uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references vendors(id) on delete cascade,
  item_id   uuid not null references menu_items(id) on delete cascade,
  target_date date not null,
  predicted_surplus numeric(8,2) not null,
  low  numeric(8,2) not null,
  high numeric(8,2) not null,
  model text not null check (model in ('baseline','ridge')),
  recommended_production int not null,
  created_at timestamptz not null default now(),
  unique (vendor_id, item_id, target_date)
);

create table model_runs (
  id        uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references vendors(id) on delete cascade,
  run_at    timestamptz not null default now(),
  mape_model    numeric(6,2),
  mape_baseline numeric(6,2),
  train_days int not null,
  test_days  int not null,
  chosen_model text not null,
  details jsonb   -- test-day predicted vs actual, coefficients, top drivers
);

create table listings (
  id         uuid primary key default gen_random_uuid(),
  vendor_id  uuid not null references vendors(id) on delete cascade,
  item_id    uuid references menu_items(id) on delete set null,
  kind       listing_kind not null default 'item',
  title      text not null,
  description text,
  photo_urls text[] not null default '{}',
  bag_contents jsonb,                     -- surprise bag: [{item_id, qty}]
  perishability_class perish_class not null,
  veg        boolean not null default true,
  allergens  text[] not null default '{}',
  qty_total     int not null check (qty_total > 0),
  qty_available int not null check (qty_available >= 0),
  mrp_paise         int not null check (mrp_paise > 0),
  start_price_paise int not null,
  floor_price_paise int not null,
  pace_paused_progress numeric(6,5),     -- demand pacing checkpoint (see DECISIONS.md)
  pickup_start timestamptz not null,
  pickup_end   timestamptz not null,
  prepared_at  timestamptz not null,
  safe_until   timestamptz not null,
  status listing_status not null default 'draft',
  source listing_source not null default 'manual',
  is_expected boolean not null default false,   -- created from forecast, qty to confirm
  created_at timestamptz not null default now(),
  check (qty_available <= qty_total),
  check (pickup_end > pickup_start),
  check (safe_until > prepared_at),
  -- profit invariant: sellable listings never priced below floor
  check (status in ('donation','draft','expired','closed') or start_price_paise >= floor_price_paise)
);
create index on listings(status, pickup_end);
create index on listings(vendor_id, created_at desc);

create table reservations (
  id          uuid primary key default gen_random_uuid(),
  listing_id  uuid not null references listings(id) on delete cascade,
  customer_id uuid not null references profiles(id) on delete cascade,
  qty         int not null check (qty > 0),
  unit_price_paise int not null check (unit_price_paise > 0),
  total_paise      int not null check (total_paise > 0),
  status reservation_status not null default 'held',
  pickup_code text not null,                       -- 4 digits
  qr_token    text not null unique default encode(gen_random_bytes(16), 'hex'),
  held_until  timestamptz not null,
  eta_minutes int,
  payment_ref text,                                -- "TEST-..." for simulated payments
  created_at   timestamptz not null default now(),
  paid_at      timestamptz,
  ready_at     timestamptz,
  picked_up_at timestamptz
);
create index on reservations(customer_id, created_at desc);
create index on reservations(listing_id);
create index on reservations(status, held_until);

create table reservation_events (
  id uuid primary key default gen_random_uuid(),
  reservation_id uuid not null references reservations(id) on delete cascade,
  status reservation_status not null,
  at  timestamptz not null default app_now(),
  by  uuid references profiles(id)
);
create index on reservation_events(reservation_id, at);

create table charities (
  id         uuid primary key default gen_random_uuid(),
  owner_id   uuid not null unique references profiles(id) on delete cascade,
  name       text not null,
  address    text not null,
  location   geography(Point, 4326) not null,
  registration_no text not null,
  verified   boolean not null default false,
  capacity_meals_per_day int not null default 50,
  accepts_classes perish_class[] not null default '{B,C,D}',
  veg_only   boolean not null default false,
  created_at timestamptz not null default now(),
  check (not ('A' = any(accepts_classes)))       -- class A is never donated
);
create index on charities using gist(location);

create table donation_claims (
  id         uuid primary key default gen_random_uuid(),
  listing_id uuid not null references listings(id) on delete cascade,
  charity_id uuid not null references charities(id) on delete cascade,
  qty        int not null check (qty > 0),
  pickup_code text not null,
  status claim_status not null default 'claimed',
  created_at   timestamptz not null default app_now(),
  picked_up_at timestamptz,
  delivered_at timestamptz
);

create table reviews (
  id             uuid primary key default gen_random_uuid(),
  reservation_id uuid not null unique references reservations(id) on delete cascade,
  vendor_id      uuid not null references vendors(id) on delete cascade,
  customer_id    uuid not null references profiles(id) on delete cascade,
  stars smallint not null check (stars between 1 and 5),
  matched_description boolean not null,
  comment   text,
  photo_url text,
  created_at timestamptz not null default now()
);

create table favourites (
  customer_id uuid references profiles(id) on delete cascade,
  vendor_id   uuid references vendors(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (customer_id, vendor_id)
);

create table notifications (
  id      uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  type    text not null,
  title   text not null,
  body    text,
  link    text,
  read    boolean not null default false,
  created_at timestamptz not null default now()
);
create index on notifications(user_id, read, created_at desc);

create table badges (
  id   uuid primary key default gen_random_uuid(),
  code text unique not null,
  name text not null,
  description text not null,
  icon text not null
);
create table user_badges (
  user_id    uuid references profiles(id) on delete cascade,
  badge_code text references badges(code),
  earned_at  timestamptz not null default now(),
  primary key (user_id, badge_code)
);

-- ---------------------------------------------------------------------
-- Role helpers (security definer so RLS policies can call them)
-- ---------------------------------------------------------------------
create or replace function my_role() returns user_role
language sql stable security definer set search_path = public as $$
  select role from profiles where id = auth.uid();
$$;
create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(my_role() = 'admin', false);
$$;
create or replace function my_vendor_id() returns uuid
language sql stable security definer set search_path = public as $$
  select id from vendors where owner_id = auth.uid();
$$;
create or replace function my_charity_id() returns uuid
language sql stable security definer set search_path = public as $$
  select id from charities where owner_id = auth.uid();
$$;

-- New auth user → profile. Admin can never be self-assigned at signup.
create or replace function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare r text := coalesce(new.raw_user_meta_data->>'role', 'customer');
begin
  if r not in ('vendor','customer','charity') then r := 'customer'; end if;
  insert into profiles(id, role, full_name)
  values (new.id, r::user_role, new.raw_user_meta_data->>'full_name');
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function handle_new_user();

-- ---------------------------------------------------------------------
-- Pricing (mirrors /lib/engine/pricing.ts exactly; tested for parity)
-- ---------------------------------------------------------------------
create or replace function ceil_to_500(p numeric) returns int
language sql immutable as $$ select (ceil(p / 500.0) * 500)::int $$;
create or replace function round_to_500(p numeric) returns int
language sql immutable as $$ select (round(p / 500.0) * 500)::int $$;

create or replace function price_floor(cost int, margin_pct numeric, packaging int, commission_pct numeric)
returns int language sql immutable as $$
  select ceil_to_500((cost * (1 + margin_pct/100.0) + packaging) / (1 - commission_pct/100.0));
$$;
create or replace function price_start(mrp int, min_discount_pct numeric)
returns int language sql immutable as $$
  select round_to_500(mrp * (1 - min_discount_pct/100.0));
$$;

-- Live price: linear decay start → floor across the pickup window.
-- Demand pacing: if sold > 1.2 × expected-so-far, decay holds at the checkpoint.
create or replace function listing_price_at(l listings, t timestamptz) returns int
language plpgsql stable as $$
declare
  win   numeric := extract(epoch from (l.pickup_end - l.pickup_start));
  prog  numeric := greatest(0, least(1, extract(epoch from (t - l.pickup_start)) / win));
  sold_frac numeric := (l.qty_total - l.qty_available)::numeric / l.qty_total;
  p numeric;
begin
  if l.pace_paused_progress is not null and sold_frac > 1.2 * prog then
    prog := least(prog, l.pace_paused_progress);
  end if;
  p := l.start_price_paise - (l.start_price_paise - l.floor_price_paise) * prog;
  return greatest(l.floor_price_paise, round_to_500(p));
end $$;

create or replace function current_price(p_listing uuid) returns int
language sql stable as $$
  select listing_price_at(l, app_now()) from listings l where id = p_listing;
$$;

-- ---------------------------------------------------------------------
-- Atomic reservation RPC
-- ---------------------------------------------------------------------
create or replace function reserve_listing(p_listing uuid, p_qty int)
returns reservations language plpgsql security definer set search_path = public as $$
declare
  l listings; r reservations; price int; t timestamptz := app_now();
  prog numeric; sold_frac numeric;
begin
  if auth.uid() is null or my_role() <> 'customer' then
    raise exception 'ONLY_CUSTOMERS' using errcode = 'P0001';
  end if;
  if p_qty < 1 or p_qty > 5 then raise exception 'BAD_QTY' using errcode = 'P0001'; end if;

  select * into l from listings where id = p_listing for update;   -- row lock
  if not found or l.status <> 'live' then raise exception 'NOT_AVAILABLE' using errcode='P0001'; end if;
  if t >= l.safe_until or t >= l.pickup_end then raise exception 'PAST_SAFE_TIME' using errcode='P0001'; end if;
  if l.qty_available < p_qty then raise exception 'NOT_ENOUGH_LEFT' using errcode='P0001'; end if;

  price := listing_price_at(l, t);
  if price < l.floor_price_paise then raise exception 'BELOW_FLOOR' using errcode='P0001'; end if;

  update listings set
    qty_available = qty_available - p_qty,
    status = case when qty_available - p_qty = 0 then 'sold_out'::listing_status else status end
  where id = l.id returning * into l;

  -- demand pacing checkpoint
  prog := greatest(0, least(1, extract(epoch from (t - l.pickup_start)) / extract(epoch from (l.pickup_end - l.pickup_start))));
  sold_frac := (l.qty_total - l.qty_available)::numeric / l.qty_total;
  if sold_frac > 1.2 * prog and l.pace_paused_progress is null then
    update listings set pace_paused_progress = prog where id = l.id;
  end if;

  insert into reservations(listing_id, customer_id, qty, unit_price_paise, total_paise,
                           pickup_code, held_until)
  values (l.id, auth.uid(), p_qty, price, price * p_qty,
          lpad((floor(random()*10000))::int::text, 4, '0'), t + interval '10 minutes')
  returning * into r;

  insert into reservation_events(reservation_id, status, by) values (r.id, 'held', auth.uid());
  return r;
end $$;

-- Status transitions (pay, ready, on_the_way, picked_up, cancel, no_show) are separate
-- security-definer RPCs with role + state-machine checks; written in Phase 5.

-- Expire unpaid holds → return quantity. Runs every minute.
create or replace function expire_holds() returns int
language plpgsql security definer set search_path = public as $$
declare n int := 0; rec record;
begin
  for rec in select * from reservations
             where status = 'held' and held_until < app_now() for update skip locked loop
    update reservations set status = 'expired' where id = rec.id;
    insert into reservation_events(reservation_id, status) values (rec.id, 'expired');
    update listings set qty_available = qty_available + rec.qty,
      status = case when status = 'sold_out' then 'live'::listing_status else status end
    where id = rec.listing_id;
    n := n + 1;
  end loop;
  -- unsafe listings expire
  update listings set status = 'expired'
   where status in ('live','sold_out','donation') and safe_until <= app_now();
  return n;
end $$;
select cron.schedule('expire-holds', '* * * * *', $$select expire_holds()$$);

-- ---------------------------------------------------------------------
-- Atomic donation claim RPC
-- ---------------------------------------------------------------------
create or replace function claim_donation(p_listing uuid, p_qty int)
returns donation_claims language plpgsql security definer set search_path = public as $$
declare l listings; c charities; d donation_claims;
begin
  select * into c from charities where owner_id = auth.uid();
  if not found or not c.verified then raise exception 'CHARITY_NOT_VERIFIED' using errcode='P0001'; end if;
  select * into l from listings where id = p_listing for update;
  if not found or l.status <> 'donation' then raise exception 'NOT_AVAILABLE' using errcode='P0001'; end if;
  if l.perishability_class = 'A' or not (l.perishability_class = any(c.accepts_classes)) then
    raise exception 'CLASS_NOT_ACCEPTED' using errcode='P0001'; end if;
  if c.veg_only and not l.veg then raise exception 'NOT_VEG' using errcode='P0001'; end if;
  if app_now() >= l.safe_until then raise exception 'PAST_SAFE_TIME' using errcode='P0001'; end if;
  if l.qty_available < p_qty then raise exception 'NOT_ENOUGH_LEFT' using errcode='P0001'; end if;

  update listings set qty_available = qty_available - p_qty,
    status = case when qty_available - p_qty = 0 then 'closed'::listing_status else status end
  where id = l.id;
  insert into donation_claims(listing_id, charity_id, qty, pickup_code)
  values (l.id, c.id, p_qty, lpad((floor(random()*10000))::int::text, 4, '0'))
  returning * into d;
  return d;
end $$;

-- ---------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------
alter table app_settings       enable row level security;
alter table profiles           enable row level security;
alter table vendors            enable row level security;
alter table menu_items         enable row level security;
alter table daily_logs         enable row level security;
alter table forecasts          enable row level security;
alter table model_runs         enable row level security;
alter table listings           enable row level security;
alter table reservations       enable row level security;
alter table reservation_events enable row level security;
alter table charities          enable row level security;
alter table donation_claims    enable row level security;
alter table reviews            enable row level security;
alter table favourites         enable row level security;
alter table notifications      enable row level security;
alter table badges             enable row level security;
alter table user_badges        enable row level security;

-- settings: readable by all signed-in users; only admin writes
create policy settings_read  on app_settings for select using (auth.uid() is not null);
create policy settings_admin on app_settings for all using (is_admin()) with check (is_admin());

-- profiles: self + admin; role column cannot be changed by the user (trigger below)
create policy profiles_self  on profiles for select using (id = auth.uid() or is_admin());
create policy profiles_upd   on profiles for update using (id = auth.uid() or is_admin());

-- vendors: public card info readable by everyone (needed for discovery); owner writes
create policy vendors_read   on vendors for select using (true);
create policy vendors_ins    on vendors for insert with check (owner_id = auth.uid() and my_role() = 'vendor');
create policy vendors_upd    on vendors for update using (owner_id = auth.uid() or is_admin());

-- vendor-private tables
create policy menu_read      on menu_items for select using (true);  -- shown on listing pages
create policy menu_write     on menu_items for all using (vendor_id = my_vendor_id() or is_admin())
                                              with check (vendor_id = my_vendor_id() or is_admin());
create policy logs_own       on daily_logs for all using (vendor_id = my_vendor_id() or is_admin())
                                              with check (vendor_id = my_vendor_id() or is_admin());
create policy fc_own         on forecasts  for all using (vendor_id = my_vendor_id() or is_admin())
                                              with check (vendor_id = my_vendor_id() or is_admin());
create policy runs_own       on model_runs for all using (vendor_id = my_vendor_id() or is_admin())
                                              with check (vendor_id = my_vendor_id() or is_admin());

-- listings
create policy listings_vendor   on listings for all using (vendor_id = my_vendor_id() or is_admin())
                                               with check (vendor_id = my_vendor_id() or is_admin());
create policy listings_customer on listings for select using (status in ('live','sold_out'));
create policy listings_charity  on listings for select using (status = 'donation' and my_role() = 'charity');

-- reservations: writes only via RPCs
create policy res_customer on reservations for select using (customer_id = auth.uid());
create policy res_vendor   on reservations for select using (
  exists (select 1 from listings l where l.id = listing_id and l.vendor_id = my_vendor_id()));
create policy res_admin    on reservations for select using (is_admin());
create policy resev_read   on reservation_events for select using (
  exists (select 1 from reservations r join listings l on l.id = r.listing_id
          where r.id = reservation_id
            and (r.customer_id = auth.uid() or l.vendor_id = my_vendor_id() or is_admin())));

-- charities
create policy charity_read  on charities for select using (owner_id = auth.uid() or is_admin() or verified);
create policy charity_ins   on charities for insert with check (owner_id = auth.uid() and my_role() = 'charity');
create policy charity_upd   on charities for update using (owner_id = auth.uid() or is_admin());
create policy claims_read   on donation_claims for select using (
  charity_id = my_charity_id() or is_admin()
  or exists (select 1 from listings l where l.id = listing_id and l.vendor_id = my_vendor_id()));

-- reviews: public read; insert by the customer of a picked-up reservation
create policy reviews_read on reviews for select using (true);
create policy reviews_ins  on reviews for insert with check (
  customer_id = auth.uid() and exists (select 1 from reservations r
    where r.id = reservation_id and r.customer_id = auth.uid() and r.status = 'picked_up'));

create policy fav_own   on favourites    for all using (customer_id = auth.uid()) with check (customer_id = auth.uid());
create policy notif_own on notifications for all using (user_id = auth.uid())     with check (user_id = auth.uid());
create policy badges_read on badges for select using (true);
create policy ub_read   on user_badges   for select using (true);   -- leaderboard / share cards

-- prevent users from promoting themselves
create or replace function lock_role() returns trigger language plpgsql as $$
begin
  if new.role <> old.role and not is_admin() then new.role := old.role; end if;
  return new;
end $$;
create trigger profiles_lock_role before update on profiles for each row execute function lock_role();

-- ---------------------------------------------------------------------
-- Views
-- ---------------------------------------------------------------------
create or replace view vendor_daily_kpis with (security_invoker = true) as
select d.vendor_id, d.date,
       sum(d.produced_qty) produced, sum(d.sold_full_price_qty) sold,
       sum(d.rescued_qty) rescued, sum(d.donated_qty) donated, sum(d.wasted_qty) wasted,
       sum((d.rescued_qty + d.donated_qty) * m.avg_weight_g) / 1000.0 as kg_saved
from daily_logs d join menu_items m on m.id = d.item_id
group by d.vendor_id, d.date;

-- impact: public, aggregate-only (no personal data exposed)
create or replace view impact_totals as
select 'global'::text scope, null::uuid subject_id,
       coalesce(sum(r.qty * coalesce(m.avg_weight_g, 250)), 0) / 1000.0 as kg_rescued,
       coalesce(sum(l.mrp_paise * r.qty - r.total_paise), 0) as paise_saved,
       count(*) as orders
from reservations r join listings l on l.id = r.listing_id
left join menu_items m on m.id = l.item_id
where r.status = 'picked_up';
-- per-vendor and per-customer variants added in Phase 7 (CO2e and meals derived in /lib/engine/impact.ts)

-- ---------------------------------------------------------------------
-- Realtime
-- ---------------------------------------------------------------------
alter publication supabase_realtime add table listings, reservations, reservation_events, notifications, donation_claims;
