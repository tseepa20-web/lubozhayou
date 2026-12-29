-- =====================================================================
-- «Любожаю» — SQL-схема для облачной синхронизации через Supabase
-- Выполните в Supabase Dashboard -> SQL Editor -> New query -> Run
-- =====================================================================

create table if not exists public.lyubozhayu_items (
  room_id text not null,
  item_id text not null,
  kind text not null,
  payload jsonb not null default '{}'::jsonb,
  updated_at bigint not null,
  deleted boolean not null default false,
  primary key (room_id, item_id)
);

create index if not exists idx_lyubozhayu_room_updated
  on public.lyubozhayu_items (room_id, updated_at);

alter table public.lyubozhayu_items enable row level security;

drop policy if exists "lyubozhayu_room_rw" on public.lyubozhayu_items;
create policy "lyubozhayu_room_rw"
  on public.lyubozhayu_items
  for all
  to anon, authenticated
  using (length(room_id) >= 12)
  with check (length(room_id) >= 12);

-- Совет по безопасности:
-- 1. Не загружайте свой API-ключ и код комнаты в публичный репозиторий GitHub.
-- 2. Введите их внутри приложения («Ещё -> Supabase»), нажмите
--    «Проверить и подключить», затем «Скопировать приглашение для половинки»
--    и отправьте строку LBJCFG:... на второй телефон в личные сообщения.
-- 3. Если после 17:00 мобильный интернет ограничен и Supabase временно
--    не отвечает, все действия копятся в локальной очереди и синхронизируются
--    автоматически, как только связь восстанавливается.
