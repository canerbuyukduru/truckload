-- ============================================================
-- YÜKBUL Uygulaması — Supabase PostgreSQL Şeması
-- Supabase Dashboard → SQL Editor'a bu dosyayı yapıştır ve çalıştır
-- ============================================================

-- 1. UUID eklentisi (Supabase'de zaten aktif)
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================
-- YÜKLER TABLOSU (Ana tablo)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.loads (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Güzergah
    origin_city         TEXT NOT NULL,          -- Çıkış ili (ör: "Adana")
    origin_district     TEXT,                   -- Çıkış ilçesi (opsiyonel)
    destination_city    TEXT NOT NULL,          -- Varış ili
    destination_district TEXT,                  -- Varış ilçesi (opsiyonel)
    
    -- Araç ve Yük Bilgisi
    vehicle_type    TEXT,   -- tir | kamyon | kamyonet | cekici | diger
    body_type       TEXT,   -- kapali | acik | damper | frigo | tenteli | lowbed | sal | diger
    tonnage         NUMERIC(6, 2),              -- Tonaj (ör: 24.0)
    
    -- Ödeme
    price           TEXT,                       -- Serbest metin (ör: "18.000 TL")
    payment_type    TEXT DEFAULT 'belirtilmemis', -- pesin | vadeli | belirtilmemis
    
    -- İletişim
    contact_phone   TEXT NOT NULL,              -- İletişim telefonu
    
    -- Kaynak ve Ham Metin
    source          TEXT DEFAULT 'app',         -- app | whatsapp
    raw_text        TEXT,                       -- WhatsApp'tan gelen orijinal metin
    
    -- İlan Şirket Sahibi (opsiyonel, şirket girişi yapanlar için)
    posted_by       UUID REFERENCES auth.users(id),
    
    -- Durum ve Süre
    is_active       BOOLEAN DEFAULT TRUE,
    expires_at      TIMESTAMPTZ DEFAULT NOW() + INTERVAL '24 hours',  -- 24 saat
    created_at      TIMESTAMPTZ DEFAULT NOW(),
    updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- HIZLI ARAMA İÇİN İNDEKSLER
-- ============================================================

-- Güzergah araması (en çok kullanılan sorgu)
CREATE INDEX IF NOT EXISTS idx_loads_route
    ON public.loads (origin_city, destination_city)
    WHERE is_active = TRUE;

-- Çıkış ili (GPS modu için)
CREATE INDEX IF NOT EXISTS idx_loads_origin
    ON public.loads (origin_city)
    WHERE is_active = TRUE;

-- Süresi dolmamış aktif ilanlar
CREATE INDEX IF NOT EXISTS idx_loads_active_expires
    ON public.loads (expires_at)
    WHERE is_active = TRUE;

-- Oluşturulma tarihi (sıralama için)
CREATE INDEX IF NOT EXISTS idx_loads_created_at
    ON public.loads (created_at DESC);

-- ============================================================
-- OTOMATİK updated_at GÜNCELEME TRIGGER'I
-- ============================================================
CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_loads_updated_at ON public.loads;
CREATE TRIGGER trg_loads_updated_at
    BEFORE UPDATE ON public.loads
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- ============================================================
-- SÜRESI DOLAN İLANLARI OTOMATİK KAPATMA
-- (Supabase Dashboard → Database → Cron Jobs'a ekle)
-- Zamanlama: her saat başı
-- ============================================================
-- SELECT cron.schedule(
--   'expire-loads',
--   '0 * * * *',
--   $$UPDATE public.loads SET is_active = FALSE WHERE expires_at < NOW() AND is_active = TRUE$$
-- );

-- ============================================================
-- ROW LEVEL SECURITY (Güvenlik Kuralları)
-- ============================================================
ALTER TABLE public.loads ENABLE ROW LEVEL SECURITY;

-- Herkes aktif ve süresi dolmamış ilanları okuyabilir (şoförler üye olmadan görebilir)
CREATE POLICY "Herkes aktif ilanları görebilir"
    ON public.loads
    FOR SELECT
    USING (is_active = TRUE AND expires_at > NOW());

-- Sadece giriş yapmış şirketler ilan ekleyebilir
CREATE POLICY "Giriş yapanlar ilan ekleyebilir"
    ON public.loads
    FOR INSERT
    TO authenticated
    WITH CHECK (TRUE);

-- İlanı ekleyen şirket kendi ilanını güncelleyebilir
CREATE POLICY "Kendi ilanını güncelleyebilir"
    ON public.loads
    FOR UPDATE
    TO authenticated
    USING (auth.uid() = posted_by);

-- ============================================================
-- ÖRNEK TEST VERİSİ (isteğe bağlı, geliştirme için)
-- ============================================================
INSERT INTO public.loads 
    (origin_city, destination_city, vehicle_type, body_type, tonnage, price, payment_type, contact_phone, source)
VALUES
    ('Adana',    'Konya',    'tir',     'kapali',  24.0, '18.000 TL',  'pesin',  '05321234567', 'app'),
    ('Adana',    'Ankara',   'tir',     'tenteli', 20.0, '22.000 TL',  'pesin',  '05329876543', 'whatsapp'),
    ('Mersin',   'Konya',    'kamyon',  'acik',    15.0, '12.000 TL',  'vadeli', '05441112233', 'app'),
    ('İstanbul', 'Ankara',   'tir',     'frigo',   20.0, NULL,         'pesin',  '05551234567', 'whatsapp'),
    ('Ankara',   'İzmir',    'tir',     'kapali',  22.0, '20.000 TL',  'pesin',  '05561234567', 'app'),
    ('İzmir',    'İstanbul', 'kamyon',  'damper',  18.0, '15.000 TL',  'vadeli', '05321111111', 'app'),
    ('Bursa',    'İstanbul', 'kamyonet','kapali',   5.0, '5.000 TL',   'pesin',  '05442222222', 'whatsapp'),
    ('Gaziantep','Ankara',   'tir',     'tenteli', 24.0, '25.000 TL',  'pesin',  '05333333333', 'app');
