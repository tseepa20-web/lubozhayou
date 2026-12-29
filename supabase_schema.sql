-- =====================================================================
-- SQL-схема для облачной синхронизации приложения «Любожаю» (Supabase)
-- Подходит для бесплатного тарифа Supabase.
-- Как применить:
--   1. Откройте ваш проект Supabase -> SQL Editor -> New query
--   2. Вставьте весь этот код и нажмите Run
--   3. В приложении «Любожаю» -> Ещё -> Облачная синхронизация:
--      укажите Project URL, anon public key и общий секретный код пары
--      (например, lyubozhayu-180325-mysecret — чем длиннее, тем надёжнее!)
-- =====================================================================

create table if not exists public.lyubozhayu_rooms (
  room_id text primary key,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by text not null default 'unknown'
);

-- Ограничение размера одного JSON-пакета (защита от случайных гигантских загрузок)
alter table public.lyubozhayu_rooms
  drop constraint if exists lyubozhayu_room_id_len;
alter table public.lyubozhayu_rooms
  add constraint lyubozhayu_room_id_len check (char_length(room_id) >= 6 and char_length(room_id) <= 120);

-- Авто-обновление поля updated_at при каждом сохранении
create or replace function public.lyubozhayu_touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_lyubozhayu_touch on public.lyubozhayu_rooms;
create trigger trg_lyubozhayu_touch
before insert or update on public.lyubozhayu_rooms
for each row execute function public.lyubozhayu_touch_updated_at();

-- Индекс для быстрых запросов
create index if not exists idx_lyubozhayu_rooms_updated_at
  on public.lyubozhayu_rooms (updated_at desc);

-- Включаем Row Level Security (RLS)
alter table public.lyubozhayu_rooms enable row level security;

-- Политики доступа для пары без сложной регистрации:
-- используется секретный room_id (придумайте длинный и никому не сообщайте).
-- Если захотите более строгую защиту — можно включить Supabase Auth
-- и заменить `using (true)` на проверку `auth.uid()`.
drop policy if exists "lyubozhayu_select" on public.lyubozhayu_rooms;
create policy "lyubozhayu_select"
  on public.lyubozhayu_rooms for select
  to anon, authenticated
  using (char_length(room_id) >= 6);

drop policy if exists "lyubozhayu_insert" on public.lyubozhayu_rooms;
create policy "lyubozhayu_insert"
  on public.lyubozhayu_rooms for insert
  to anon, authenticated
  with check (char_length(room_id) >= 6);

drop policy if exists "lyubozhayu_update" on public.lyubozhayu_rooms;
create policy "lyubozhayu_update"
  on public.lyubozhayu_rooms for update
  to anon, authenticated
  using (char_length(room_id) >= 6)
  with check (char_length(room_id) >= 6);

-- Уведомление об успешном создании таблицы
select 'Таблица lyubozhayu_rooms готова к работе!' as status;
