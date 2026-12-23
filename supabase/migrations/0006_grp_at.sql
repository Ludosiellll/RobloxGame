-- Когда человек выбрал группу. Выбирают и в боте, и в приложении (там выбор может ждать связи): важнее последний.
alter table public.sched_users add column if not exists grp_at timestamptz;
