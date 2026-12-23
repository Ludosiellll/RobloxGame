-- Версия кнопок под полем ввода у подписчика: когда кнопки меняются, бот присылает их заново.
alter table public.sched_users add column if not exists kb smallint not null default 0;
-- Журнал проверок сайта: что было выложено, что бот прочитал, сколько писем отправил, какие были ошибки.
create table if not exists public.sched_log (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  data jsonb not null
);
alter table public.sched_log enable row level security;
grant select, insert, delete on public.sched_log to service_role;
