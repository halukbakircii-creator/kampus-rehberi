# Kampüs Rehberi

Görme engelli öğrenciler için sesli kampüs yönlendirme uygulaması (Flutter, Android). Geliştirme aşamasındadır.

## Özellikler
- Yürüyerek bina içi harita kaydı, merdiven desteği
- Adım ve dönüş algılama, sesli ve titreşimli yönlendirme
- Sesli komut ve okunan düğmeler
- Dış mekânda GPS rotası, yakınını arama
- Yardımcı sekmesi ve Wi-Fi ile konum doğrulama
- Üniversiteye göre harita

## Çalıştırma
`flutter create --platforms=android .` ardından `flutter run`

## Üniversiteni ekle
1. Uygulamada koridorları kaydet, "Haritayı paylaş" de.
2. Panodaki metni `haritalar/universiten.json` dosyasına yapıştır.
3. Pull request aç.

## Sınırlar
Engel ve basamak algılamaz, konum tahminidir. Beyaz baston veya refakatçinin yerini tutmaz.
