-- 0024: payment_methods
-- What: a table holding the bank / JazzCash / Easypaisa details a student
--       pays to, one row per method per market.
-- Why:  payment details must live in the database, not in code, and be
--       shown to signed-in students. Read-only for students; rows are
--       added by me in the SQL Editor. Modeled on the services table.

create table public.payment_methods (
  id             uuid primary key default gen_random_uuid(),
  market_id      uuid not null references public.markets(id) on delete cascade,
  method         text not null check (method in ('bank', 'jazzcash', 'easypaisa')),
  account_title  text not null,
  account_number text not null,
  bank_name      text,
  instructions   text,
  sort_order     integer not null default 0,
  is_active      boolean not null default true,
  created_at     timestamptz not null default now()
);

alter table public.payment_methods enable row level security;

revoke all on public.payment_methods from public;
revoke all on public.payment_methods from anon;
revoke all on public.payment_methods from authenticated;
grant select on public.payment_methods to authenticated;

create policy "Signed in users view active payment methods"
  on public.payment_methods
  for select
  to authenticated
  using (is_active);