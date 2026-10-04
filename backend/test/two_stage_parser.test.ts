// backend/test/two_stage_parser.test.ts
// İki Aşamalı Parser için deterministik şablon testi

import { parseTemplateText } from '../src/two_stage_parser.js';

const SAMPLE_TEMPLATE_OUTPUT = `
[ILAN]
CIKIS_IL: Hatay
CIKIS_ILCE: Dörtyol
VARIS_IL: Tekirdağ
VARIS_ILCE: Marmara Ereğlisi
ARAC: tir
KASA: kapali
TONAJ: 3.75
YUK: palet
FIYAT: -
ODEME: belirtilmemis
TARIH: -
TELEFONLAR: 05326326958
[/ILAN]

[ILAN]
CIKIS_IL: Bolu
CIKIS_ILCE: -
VARIS_IL: İstanbul
VARIS_ILCE: Avrupa Yakası
ARAC: kamyon
KASA: frigo
TONAJ: -
YUK: -
FIYAT: 25.000 TL
ODEME: pesin
TARIH: Yarın
TELEFONLAR: 05013213100, 05436838733
[/ILAN]
`;

const parsed = parseTemplateText(SAMPLE_TEMPLATE_OUTPUT);
console.log('Bulunan ilan sayısı:', parsed.length);
console.log(JSON.stringify(parsed, null, 2));

if (parsed.length === 2 && parsed[0].origin_city === 'Hatay' && parsed[1].destination_city === 'İstanbul') {
  console.log('✅ Test Başarılı: İki aşamalı parser mükemmel çalışıyor.');
} else {
  console.error('❌ Test Başarısız!');
  process.exit(1);
}
