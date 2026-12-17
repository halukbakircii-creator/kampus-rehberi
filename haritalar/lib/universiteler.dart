// Her satır: Şehir:Ad;Ad  ("Üniversitesi" eki otomatik eklenir)
const _liste = '''
Adana:Adana Alparslan Türkeş Bilim ve Teknoloji;Çukurova
Adıyaman:Adıyaman
Afyonkarahisar:Afyon Kocatepe;Afyonkarahisar Sağlık Bilimleri
Ağrı:Ağrı İbrahim Çeçen
Aksaray:Aksaray
Amasya:Amasya
Ankara:Anka Teknoloji;Ankara;Ankara Bilim;Ankara Hacı Bayram Veli;Ankara Medipol;Ankara Müzik ve Güzel Sanatlar;Ankara Sosyal Bilimler;Ankara Yıldırım Beyazıt;Atılım;Başkent;Çankaya;Gazi;Hacettepe;İhsan Doğramacı Bilkent;Lokman Hekim;Orta Doğu Teknik;Ostim Teknik;Polis Akademisi;TED;TOBB Ekonomi ve Teknoloji;Türk Hava Kurumu;Ufuk;Yüksek İhtisas
Antalya:Akdeniz;Alanya Alaaddin Keykubat;Alanya;Antalya Belek;Antalya Bilim
Ardahan:Ardahan
Artvin:Artvin Çoruh
Aydın:Aydın Adnan Menderes
Balıkesir:Balıkesir;Bandırma Onyedi Eylül
Bartın:Bartın
Batman:Batman
Bayburt:Bayburt
Bilecik:Bilecik Şeyh Edebali
Bingöl:Bingöl
Bitlis:Bitlis Eren
Bolu:Bolu Abant İzzet Baysal
Burdur:Burdur Mehmet Akif Ersoy
Bursa:Bursa Teknik;Bursa Uludağ;Mudanya
Çanakkale:Çanakkale Onsekiz Mart
Çankırı:Çankırı Karatekin
Çorum:Hitit
Denizli:Pamukkale
Diyarbakır:Dicle
Düzce:Düzce
Edirne:Trakya
Elazığ:Fırat
Erzincan:Erzincan Binali Yıldırım
Erzurum:Atatürk;Erzurum Teknik
Eskişehir:Anadolu;Eskişehir Osmangazi;Eskişehir Teknik
Gaziantep:Gaziantep;Gaziantep İslam Bilim ve Teknoloji;Hasan Kalyoncu;Sanko
Giresun:Giresun
Gümüşhane:Gümüşhane
Hakkari:Hakkari
Hatay:Hatay Mustafa Kemal;İskenderun Teknik
Iğdır:Iğdır
Isparta:Isparta Uygulamalı Bilimler;Süleyman Demirel
İstanbul:Acıbadem;Bahçeşehir;Beykent;Bezmialem Vakıf;Biruni;Boğaziçi;Demiroğlu Bilim;Doğuş;Fatih Sultan Mehmet;Fenerbahçe;Galatasaray;Haliç;Işık;İbn Haldun;İstanbul;İstanbul 29 Mayıs;İstanbul Altınbaş;İstanbul Arel;İstanbul Atlas;İstanbul Aydın;İstanbul Beykoz;İstanbul Bilgi;İstanbul Esenyurt;İstanbul Gedik;İstanbul Gelişim;İstanbul Kent;İstanbul Kültür;İstanbul Medeniyet;İstanbul Medipol;İstanbul Okan;İstanbul Rumeli;İstanbul Sabahattin Zaim;İstanbul Teknik;İstanbul Ticaret;İstanbul Topkapı;İstanbul Üniversitesi-Cerrahpaşa;İstinye;Kadir Has;Koç;Maltepe;Marmara;MEF;Milli Savunma;Mimar Sinan Güzel Sanatlar;Nişantaşı;Özyeğin;Piri Reis;Sabancı;Sağlık Bilimleri;Türk-Alman;Üsküdar;Yeditepe;Yeni Yüzyıl;Yıldız Teknik
İzmir:Dokuz Eylül;Ege;İzmir Bakırçay;İzmir Demokrasi;İzmir Ekonomi;İzmir Kâtip Çelebi;İzmir Tınaztepe;İzmir Yüksek Teknoloji Enstitüsü;Yaşar
Kahramanmaraş:Kahramanmaraş İstiklal;Kahramanmaraş Sütçü İmam
Karabük:Karabük
Karaman:Karamanoğlu Mehmetbey
Kars:Kafkas
Kastamonu:Kastamonu
Kayseri:Abdullah Gül;Erciyes;Kayseri;Nuh Naci Yazgan
Kırıkkale:Kırıkkale
Kırklareli:Kırklareli
Kırşehir:Kırşehir Ahi Evran
Kilis:Kilis 7 Aralık
Kocaeli:Gebze Teknik;Kocaeli
Konya:Konya Gıda ve Tarım;Konya Teknik;KTO Karatay;Necmettin Erbakan;Selçuk
Kütahya:Kütahya Dumlupınar;Kütahya Sağlık Bilimleri
Malatya:İnönü;Malatya Turgut Özal
Manisa:Manisa Celal Bayar
Mardin:Mardin Artuklu
Mersin:Çağ;Mersin;Tarsus;Toros
Muğla:Muğla Sıtkı Koçman
Muş:Muş Alparslan
Nevşehir:Kapadokya;Nevşehir Hacı Bektaş Veli
Niğde:Niğde Ömer Halisdemir
Ordu:Ordu
Osmaniye:Osmaniye Korkut Ata
Rize:Recep Tayyip Erdoğan
Sakarya:Sakarya;Sakarya Uygulamalı Bilimler
Samsun:Ondokuz Mayıs;Samsun
Siirt:Siirt
Sinop:Sinop
Sivas:Sivas Bilim ve Teknoloji;Sivas Cumhuriyet
Şanlıurfa:Harran
Şırnak:Şırnak
Tekirdağ:Tekirdağ Namık Kemal
Tokat:Tokat Gaziosmanpaşa
Trabzon:Avrasya;Karadeniz Teknik;Trabzon
Tunceli:Munzur
Uşak:Uşak
Van:Van Yüzüncü Yıl
Yalova:Yalova
Yozgat:Yozgat Bozok
Zonguldak:Zonguldak Bülent Ecevit''';

/// Türkçe harfleri sadeleştirir: dosya adı ve arama için.
String slug(String s) {
  var t = s.replaceAll('İ', 'i').toLowerCase();
  const harfler = {'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u', 'â': 'a'};
  harfler.forEach((a, b) => t = t.replaceAll(a, b));
  return t.trim().replaceAll(RegExp('[^a-z0-9]+'), '-');
}

class Universite {
  Universite(this.il, String kisa)
      : id = slug(kisa),
        ad = RegExp('Üniversitesi|Akademisi|Enstitüsü').hasMatch(kisa)
            ? kisa
            : '$kisa Üniversitesi';
  final String il, id, ad;
}

final universiteler = [
  for (final satir in _liste.trim().split('\n'))
    for (final ad in satir.split(':')[1].split(';'))
      Universite(satir.split(':')[0], ad),
];
