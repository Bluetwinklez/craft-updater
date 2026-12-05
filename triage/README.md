# Craft Hub uygulama triyajı

[WordCraft](wordcraft.md) · [GridCraft](gridcraft.md) · [DeckCraft](deckcraft.md) · [DesignCraft](designcraft.md) · [PhotoCraft](photocraft.md) · [VectorCraft](vectorcraft.md) · [FigCraft](figcraft.md) · [Ortak hata kümeleri](ortak.md)

Önceliği sırasıyla veri kaybı ve güvenlik, çökme veya açılmama, dosya uyumluluğu, hız ve eksik özellik belirler. Bir uygulama en fazla 20 satır alır. Üst sırada kullanıcının adımları, dosyası veya gözlemiyle dayanak sunduğu raporlar yer alır. Tepki ve yorum sayıları aynı öncelik düzeyinde yardımcı kanıttır.

## Kayıt toplama

1. `gh api rate_limit` ile çekirdek kotayı kontrol edin. Ardından `gh api --paginate 'repos/storytold/<id>/issues?state=open&per_page=100'` sorgusunun sayfalarını alın. Bu taramada aynı sorgu, `page=N` açıkça verilerek yapıldı. Her tamamlanan sayfa diske ayrı yazıldı. Böylece bir 403 veya 429 sonrasında kota sıfırlanınca ilk eksik sayfadan devam edilebilir.
2. `pull_request` alanı olan kayıtları ve bot kayıtlarını çıkarın. Sayfalar arasında yer değiştiren aynı issue numarasını tek sayın. Bug etiketini önce inceleyin. Sonra etiketsiz kayıtlarda başlık anahtar kelimeleri, tarih, tepki ve metinle ön eleme yapın. `author_association` yardımcı ipucudur. Kullanıcı raporu ve plan isteği ayrımını metin belirler.
3. Tek uygulamada tekrarlanan veya aynı kümeyi destekleyen raporları ana kaydın test sütununa bağlantıyla ekleyin. Bir başka uygulamayı etkileyen ayrı raporun bağlantısını [ortak incelemede](ortak.md) koruyun. Aynı belirti farklı kod yollarındaysa bunları ayrı kümelerde kaydedin.
4. Kaynak commit'i uygulamanın salt okunur `HEAD` sorgusundan, tüketilen bağımlılık SHA'sını o commit'teki `Cargo.lock` içinden alın. Bir dosya farklı revizyonları birlikte taşıyorsa ilgili crate'in paket kaydına bakın.

## Kanıt ve tablo biçimi

Her tablo tarama tarihini, kaynak commit'i, sorguyu ve sayıları taşır. Elenen sayısı PR, bot ve sonuç tablosuna alınmayan benzersiz issue'ları içerir. Sayfalamada yinelenen API kaydı ayrıca sayılır. Gruplanan issue, son tablo satır sayısından düşer ve ana kayıt üzerinden okunabilir.

Sütun sırası **# · Issue · Başlık · Kategori · Kullanıcı raporu mu (dayanak) · 👍 · Yorum · Etkilenen sürüm · Windows'ta tekrar · Olası neden · Ortak kütüphane mi (crate + kanıt) · Durum · Test / commit**. `Denenmedi` yerel Windows tekrarının yapılmadığını, `—` rapor metninde doğrulanmış sürüm verilmediğini belirtir.

Ortak kök neden kaydı, her tüketicide rapor bağlantısını, uygulama ve kütüphane SHA'sını ve ilgili crate çağrısını içerir. Doğrulanmış düzeltme için ortak crate'te kırmızıdan yeşile regresyon testi ve iki tüketicide geçici Cargo `[patch]` ile hedefli doğrulama gerekir. Kamuya açık olmayan güvenlik bulgularında yalnızca “güvenlik, ayrıntı özel” yazılır.
