-- Проверка сайта колледжа каждые 10 минут с 6:00 до 22:50 по Минску (03–19 UTC).
-- <CRON_SECRET> — значение секрета CRON_SECRET функции; в репозитории его нет, оно подставляется при настройке.
select cron.unschedule('sched-tick') where exists (select 1 from cron.job where jobname = 'sched-tick');
select cron.schedule(
  'sched-tick',
  '*/10 3-19 * * *',
  $job$ select net.http_post(
    url := 'https://uqgmrekwgafdmcnknqlr.supabase.co/functions/v1/sched/tick',
    headers := jsonb_build_object('x-cron-secret', '<CRON_SECRET>'),
    timeout_milliseconds := 60000
  ) $job$
);
