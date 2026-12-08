-- Хранилище бота с расписанием: состояние (расписание, замены) и подписчики.
-- Доступ только у серверной функции (ключ service_role); для остальных таблицы закрыты.
create table if not exists public.sched_kv (
  key text primary key,
  value jsonb not null,
  updated_at timestamptz not null default now()
);
create table if not exists public.sched_users (
  chat_id bigint primary key,
  grp text,
  mode text not null default 'all' check (mode in ('all', 'mine', 'off')),
  created_at timestamptz not null default now()
);
alter table public.sched_kv enable row level security;
alter table public.sched_users enable row level security;
create extension if not exists pg_cron;
create extension if not exists pg_net;
-- серверная функция работает под ролью service_role: ей нужны права на эти таблицы
grant select, insert, update, delete on public.sched_kv, public.sched_users to service_role;
