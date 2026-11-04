// Backend ortak tipler. ParsedLoad, Gemini'den dönen JSON ve DB insert payload'ı.

export type VehicleType = 'tir' | 'kamyon' | 'kamyonet' | 'cekici' | 'diger';
export type BodyType =
  | 'tenteli'
  | 'kapali'
  | 'acik'
  | 'frigo'
  | 'damper'
  | 'lowbed'
  | 'sal'
  | 'diger';
export type PaymentType = 'pesin' | 'vadeli' | 'belirtilmemis';

export interface ParsedLoad {
  origin_city: string | null;
  origin_district?: string | null;
  destination_city: string | null;
  destination_district?: string | null;
  vehicle_type?: VehicleType | null;
  body_type?: BodyType | null;
  tonnage?: number | null;             // ton cinsinden (kg verildiyse 1000'e bölünür)
  price?: string | null;
  payment_type?: PaymentType | null;
  load_type?: string | null;           // "küspe", "mısır", "palet", "dondurma"
  pickup_date?: string | null;         // "yarın (perşembe)", "hemen"
  contact_phones?: string[] | null;    // ["05XX...", "05YY..."]
  raw_text?: string | null;            // Bu ilana ait orijinal metin kesiti
}

/// Gemini / fast-parse çıktısı: bir mesajdan 0+ ilan.
export interface ParsedBatch {
  is_load: boolean;
  loads: ParsedLoad[];
}

export interface LoadInsert {
  wa_message_id: string;
  wa_sender: string;
  wa_sender_name: string | null;
  raw_text: string;
  source: 'whatsapp';
  origin_city: string | null;
  origin_district: string | null;
  destination_city: string | null;
  destination_district: string | null;
  vehicle_type: VehicleType | null;
  body_type: BodyType | null;
  tonnage: number | null;
  price: string | null;
  payment_type: PaymentType;
  contact_phone: string | null;
  contact_phones: string[] | null;
  load_type: string | null;
  pickup_date: string | null;
}
