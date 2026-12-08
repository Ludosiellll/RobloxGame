-- Бота заблокировали: это отдельная отметка, а не выключенные уведомления.
-- Когда человек снова напишет боту, отметка снимается, и уведомления приходят как раньше.
alter table public.sched_users add column if not exists blocked boolean not null default false;
