-- Supabase SQL Editor'de bir kez çalıştır.
-- YükBul: WhatsApp'tan gelen + uygulamadan girilen yük ilanlarını tutar.

create extension if not exists "pgcrypto";

create table if not exists loads (
  id uuid primary key default gen_random_uuid(),
  wa_message_id text unique,             -- Baileys msg.key.id + "#index" (multi-ilan desteği); duplicate'leri bloke eder
  wa_sender text,                        -- JID: 905321234567@s.whatsapp.net
  wa_sender_name text,
  raw_text text,                         -- orijinal WhatsApp mesajı; app-origin kayıtlarda null olabilir
  origin_city text,
  origin_district text,
  destination_city text,
  destination_district text,
  vehicle_type text,                     -- tir|kamyon|kamyonet|cekici|diger
  body_type text,                        -- tenteli|kapali|acik|frigo|damper|lowbed|sal|diger
  tonnage numeric,                       -- TON cinsinden (kg verildiyse /1000 çevrilir)
  price text,                            -- "18.000 TL" gibi görsel
  payment_type text default 'belirtilmemis',  -- pesin|vadeli|belirtilmemis
  contact_phone text,                    -- primary telefon (ilk/en net olan)
  contact_phones jsonb,                  -- tüm telefon listesi, ["05XX...", "05YY..."]
  load_type text,                        -- yük cinsi: "küspe", "mısır", "palet", "dondurma"
  pickup_date text,                      -- yükleme zamanı serbest metin: "yarın (perşembe)", "hemen", "aynı gün"
  source text not null default 'whatsapp' check (source in ('app','whatsapp')),
  is_active boolean default true,
  expires_at timestamptz default (now() + interval '48 hours'),
  created_at timestamptz default now()
);

create index if not exists loads_created_at_idx on loads (created_at desc) where is_active;
create index if not exists loads_route_idx on loads (origin_city, destination_city) where is_active;

-- Aynı gönderenden aynı rota (origin+dest+load_type) 6 saat içinde = aynı ilan.
-- Not: wa_message_id unique zaten Baileys retry'ı engeller; bu partial index
-- de aynı rota için farklı mesaj id'leriyle gelen tekrarları önler.
create unique index if not exists loads_sender_route_unique
  on loads (wa_sender, origin_city, destination_city, coalesce(load_type, ''))
  where source = 'whatsapp' and is_active = true;

alter table loads enable row level security;

-- Flutter anon key: sadece aktif ve süresi dolmamış ilanları okur.
drop policy if exists "public_read_active" on loads;
create policy "public_read_active" on loads for select
  using (is_active = true and expires_at > now());

-- Uygulamadan ilan ekleme (yük veren tarafı): anon insert izni veriyoruz,
-- yalnız source='app' kayıtlar — WhatsApp verisini istemci sahteleyemez.
drop policy if exists "anon_insert_app_loads" on loads;
create policy "anon_insert_app_loads" on loads for insert
  with check (source = 'app');

-- Realtime için publication (Supabase default olarak zaten dinler ama garanti olsun)
alter publication supabase_realtime add table loads;
