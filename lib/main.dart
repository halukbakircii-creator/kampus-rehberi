import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'disari.dart';
import 'harita_deposu.dart';
import 'sesli.dart';
import 'uni_secimi.dart';
import 'universiteler.dart';
import 'wifi.dart';
import 'yol_bulucu.dart';

const adimEsigi = 1.2; // adım sayılmıyorsa azalt, fazla sayıyorsa artır
const adimArasiMs = 350;

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const Rehber(),
    ));

String sade(String s) => s
    .replaceAll('İ', 'i')
    .toLowerCase()
    .replaceAll(RegExp(r'[\s\-]'), '');

class Rehber extends StatefulWidget {
  const Rehber({super.key});
  @override
  State<Rehber> createState() => _RehberState();
}

class _RehberState extends State<Rehber> {
  final tts = FlutterTts();
  final stt = SpeechToText();
  final abonelikler = <StreamSubscription>[];
  SharedPreferences? kayit;
  Map<String, dynamic> noktalar = {};
  List<dynamic> yollar = [];

  String? baslangic, hedef, sonNokta; // sonNokta doluysa kayıt açık
  List<Map<String, dynamic>> rota = [];
  int sira = 0, adim = 0, basari = 0, deneme = 0;
  bool donusBekliyor = false, tepede = false, durakli = false, sor = false;
  double donus = 0, gereken = 0, bakis = 0, bolumYonu = 0;
  bool merdivende = false, yukari = true;
  String uni = 'mus-alparslan';
  Map<String, int> wifiSon = {};
  double sapma = 0;
  bool tersUyari = false, sapmaUyari = false;
  String? olcum; // 'ref' ya da 'ben'
  int olculen = 0;
  double? merdivenYonu; // doluysa merdiven kaydı sürüyor
  List<double> yercekimi = [0, 9.8, 0];
  DateTime sonAdim = DateTime.now(), sonJiro = DateTime.now();
  String mesaj = 'Hoş geldin';

  @override
  void initState() {
    super.initState();
    tts.setLanguage('tr-TR');
    WakelockPlus.enable();
    yukle().then((_) {
      if (noktalar.isEmpty) haritaIndir();
    });
    const hiz = SensorInterval.gameInterval;
    abonelikler.add(accelerometerEventStream(samplingPeriod: hiz).listen((e) {
      final yeni = [e.x, e.y, e.z];
      yercekimi = List.generate(3, (i) => 0.9 * yercekimi[i] + 0.1 * yeni[i]);
    }));
    abonelikler.add(userAccelerometerEventStream(samplingPeriod: hiz)
        .listen((e) => adimKontrol(sqrt(e.x * e.x + e.y * e.y + e.z * e.z))));
    abonelikler.add(gyroscopeEventStream(samplingPeriod: hiz)
        .listen((e) => donusKontrol([e.x, e.y, e.z])));
  }

  @override
  void dispose() {
    for (final a in abonelikler) {
      a.cancel();
    }
    tts.stop();
    stt.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  Future<void> yukle() async {
    kayit = await SharedPreferences.getInstance();
    uni = kayit!.getString('uni') ?? uni;
    final veri = jsonDecode(kayit!.getString('harita_$uni') ?? '{}');
    setState(() {
      noktalar = Map<String, dynamic>.from(veri['noktalar'] ?? {});
      yollar = List.from(veri['yollar'] ?? []);
      basari = kayit!.getInt('basari') ?? 0;
      deneme = kayit!.getInt('deneme') ?? 0;
    });
  }

  /// Kullanıcının adımı kaydedenin adımından kaç kat uzun ya da kısa.
  double get oran {
    final ref = kayit?.getInt('ref') ?? 0, ben = kayit?.getInt('ben') ?? 0;
    return ref > 0 && ben > 0 ? ben / ref : 1.0;
  }

  int get hedefAdim => max(1, ((rota[sira]['adim'] as int) * oran).round());

  /// Hedefe kalan yolun tahmini özeti (bir adım yaklaşık 65 cm sayılır).
  String get kalanOzeti {
    if (rota.isEmpty) return 'Şu an yol tarifi yok';
    final suAnMerdiven = rota[sira]['merdiven'] == true;
    var adimlar = suAnMerdiven ? 0 : max(0, hedefAdim - adim);
    var donus = 0, merdiven = suAnMerdiven ? 1 : 0;
    for (var i = sira + 1; i < rota.length; i++) {
      if (rota[i]['merdiven'] == true) {
        merdiven++;
      } else {
        adimlar += ((rota[i]['adim'] as int) * oran).round();
      }
      final fark =
          ((rota[i]['yon'] as num) - (rota[i - 1]['cikis'] as num) + 540) %
                  360 -
              180;
      if (fark.abs() > 45) donus++;
    }
    final metre = (adimlar * 0.65).round();
    return 'Hedefe yaklaşık $adimlar adım, $metre metre kaldı'
        '${donus > 0 ? ', $donus dönüş' : ''}'
        '${merdiven > 0 ? ', $merdiven merdiven' : ''}.';
  }

  void olc(String kim) {
    if (olcum == null) {
      durdur();
      olcum = kim;
      olculen = 0;
      soyle('Ölçüm yolunu yürü, sonunda aynı düğmeye bas');
    } else if (olcum == kim && olculen > 0) {
      kayit?.setInt(kim, olculen);
      olcum = null;
      soyle('$olculen adım kaydedildi');
    }
  }

  void sakla() => kayit?.setString(
      'harita_$uni', jsonEncode({'noktalar': noktalar, 'yollar': yollar}));

  void soyle(String s) {
    setState(() => mesaj = s);
    tts.speak(s);
  }

  void uyar(String s) {
    HapticFeedback.vibrate();
    soyle(s);
  }

  // ---- Yönlendirme ----
  void basla() {
    if (sonNokta != null) return;
    if (baslangic == null || hedef == null || baslangic == hedef) {
      soyle('İki farklı yer seç');
      return;
    }
    rota = yolBul(yollar, baslangic!, hedef!);
    if (rota.isEmpty) {
      soyle('Yol bulunamadı');
      return;
    }
    sira = 0;
    sor = false;
    bakis = (noktalar[baslangic]['kapidanBakis'] as num).toDouble();
    bolumHazirla('Sırtını ${noktalar[baslangic]['ad']} kapısına ver. ');
  }

  void bolumHazirla(String on) {
    final yol = rota[sira];
    adim = 0;
    donus = 0;
    sapma = 0;
    tersUyari = sapmaUyari = false;
    gereken = ((yol['yon'] as num) - bakis + 540) % 360 - 180; // artı: sağ
    donusBekliyor = gereken.abs() > 45;
    if (!donusBekliyor) {
      ileri(on);
    } else if (gereken.abs() > 135) {
      uyar('${on}Arkanı dön');
    } else {
      uyar('$on${gereken > 0 ? 'Sağa' : 'Sola'} dön');
    }
  }

  void yuru() {
    if (rota.isEmpty || !donusBekliyor) return;
    donusBekliyor = false;
    ileri('');
  }

  void ileri(String on) {
    final yol = rota[sira];
    if (yol['merdiven'] == true) {
      merdivende = true;
      uyar('${on}Önünde merdiven. Korkuluğu tut ve '
          '${yol['yukari'] == true ? 'yukarı çık' : 'aşağı in'}. '
          'Bitince Merdiven bitti düğmesine bas.');
    } else {
      uyar('$on$hedefAdim adım düz yürü.${sira > 0 ? ' $kalanOzeti' : ''}');
    }
  }

  void sonrakiBolum() {
    bakis = (rota[sira]['cikis'] as num).toDouble();
    if (++sira < rota.length) {
      bolumHazirla('Dur. ');
    } else {
      rota = [];
      baslangic = hedef;
      sor = true;
      uyar('Dur. ${noktalar[hedef]['ad']} yakınındasın. Kontrol et.');
    }
  }

  Future<void> merdivenBitti() async {
    if (merdivende) {
      merdivende = false;
      sonrakiBolum();
      return;
    }
    if (merdivenYonu == null) return;
    durakli = true;
    final c = await noktaSor(true);
    if (c != null) wifiSon = await wifiTara();
    durakli = false;
    if (c == null || c.$1.isEmpty || merdivenYonu == null) return;
    final id = sade(c.$1);
    if (id == sonNokta) return;
    final cikis = ((bakis / 90).round() * 90) % 360;
    noktalar[id] ??= <String, dynamic>{'ad': c.$1};
    if (wifiSon.isNotEmpty) noktalar[id]['wifi'] = wifiSon;
    if (c.$2 != null) noktalar[id]['kapidanBakis'] = (cikis + c.$2!) % 360;
    yollar.add({
      'a': sonNokta,
      'b': id,
      'adim': 15, // yol seçerken kullanılan yaklaşık ağırlık
      'yon': merdivenYonu,
      'cikis': cikis,
      'merdiven': true,
      'yukari': yukari
    });
    sonNokta = id;
    merdivenYonu = null;
    adim = 0;
    sakla();
    soyle('Merdiven kaydedildi');
  }

  void merdivenBasla(bool cikilacak) {
    if (sonNokta == null || adim != 0 || merdivenYonu != null) {
      soyle('Kayıtta, merdivenin başına önce nokta koy');
      return;
    }
    yukari = cikilacak;
    merdivenYonu = ((bakis / 90).round() * 90) % 360.0;
    soyle('Merdiveni yürü, bitince Merdiven bitti düğmesine bas');
  }

  void durdur() {
    setState(() {
      rota = [];
      donusBekliyor = false;
      sonNokta = null;
      merdivende = false;
      merdivenYonu = null;
      olcum = null;
    });
    soyle('Durduruldu');
  }

  // ---- Sensörler ----
  void donusKontrol(List<double> w) {
    final simdi = DateTime.now();
    final dt = simdi.difference(sonJiro).inMicroseconds / 1e6;
    sonJiro = simdi;
    final g = yercekimi;
    final boy = sqrt(g[0] * g[0] + g[1] * g[1] + g[2] * g[2]);
    if (boy == 0 || dt > 0.5 || durakli) return;
    final d = -(w[0] * g[0] + w[1] * g[1] + w[2] * g[2]) / boy * dt * 180 / pi;
    if (sonNokta != null) bakis += d;
    if (!donusBekliyor) {
      if (rota.isEmpty || merdivende) return;
      sapma += d; // artı: sağa kaydı
      if (sapma.abs() > 45 && !sapmaUyari) {
        sapmaUyari = true;
        uyar('Yönün kaydı, ${sapma > 0 ? 'sola' : 'sağa'} dön');
      } else if (sapma.abs() < 20) {
        sapmaUyari = false;
      }
      return;
    }
    donus += d;
    final ilerleme = gereken.abs() > 135 ? donus.abs() : donus * gereken.sign;
    if (ilerleme >= gereken.abs() - 25) {
      yuru();
    } else if (ilerleme < -60 && !tersUyari) {
      tersUyari = true;
      uyar('Ters tarafa döndün');
    }
  }

  void adimKontrol(double ivme) {
    if (ivme < adimEsigi / 2) tepede = false;
    final simdi = DateTime.now();
    if (tepede ||
        durakli ||
        merdivende ||
        merdivenYonu != null ||
        ivme < adimEsigi ||
        simdi.difference(sonAdim).inMilliseconds < adimArasiMs) {
      return;
    }
    tepede = true;
    sonAdim = simdi;
    if (olcum != null) {
      olculen++;
      return;
    }
    if (sonNokta != null) {
      if (adim == 0) bolumYonu = bakis;
      setState(() => adim++);
      return;
    }
    if (rota.isEmpty || donusBekliyor) return;
    setState(() => adim++);
    if (adim == hedefAdim - 3) tts.speak('3 adım kaldı');
    if (adim % 15 == 0 && adim < hedefAdim - 3) tts.speak(kalanOzeti);
    if (adim < hedefAdim) return;
    sonrakiBolum();
  }

  // ---- Sesle hedef seçme ----
  Future<void> dinle() async {
    await tts.stop();
    if (!await stt.initialize()) {
      soyle('Ses tanıma kullanılamıyor');
      return;
    }
    await stt.listen(
      listenOptions: SpeechListenOptions(localeId: 'tr_TR'),
      onResult: (r) {
        if (!r.finalResult) return;
        final soz = sade(r.recognizedWords);
        if (soz.contains('durdur')) return durdur();
        if (soz.contains('kaldı')) {
          soyle(kalanOzeti);
          return;
        }
        if (soz.contains('neredeyim')) {
          dogrula();
          return;
        }
        if (soz.contains('buradayım')) {
          for (final n in noktalar.entries) {
            if (n.value['kapidanBakis'] != null && soz.contains(n.key)) {
              setState(() => baslangic = n.key);
              soyle('Buradasın: ${n.value['ad']}');
              return;
            }
          }
          soyle('Yeri bulamadım');
          return;
        }
        if (soz.contains('tekrar')) {
          tts.speak(mesaj);
          return;
        }
        if (soz.contains('döndüm')) return yuru();
        if (soz.contains('merdiven')) {
          merdivenBitti();
          return;
        }
        if (soz.contains('başla')) return basla();
        if (soz.contains('yardım')) {
          disariAc();
          return;
        }
        for (final n in noktalar.entries) {
          if (n.value['kapidanBakis'] != null && soz.contains(n.key)) {
            setState(() => hedef = n.key);
            soyle(baslangic == null
                ? 'Neredesin, ekrandan seç'
                : 'Hedef ${n.value['ad']}. Başla de.');
            return;
          }
        }
        soyle('Yeri bulamadım');
      },
    );
  }

  void disariAc() {
    durdur();
    Navigator.push(context, MaterialPageRoute(builder: (_) => Disari(uni)));
  }

  Future<void> noktaSil() async {
    if (sonNokta != null || rota.isNotEmpty) {
      soyle('Önce durdur');
      return;
    }
    final id = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(title: const Text('Hangi nokta?'), children: [
        for (final n in noktalar.entries)
          SimpleDialogOption(
              onPressed: () => Navigator.pop(c, n.key),
              child: Text(n.value['ad'])),
      ]),
    );
    if (id == null) return;
    setState(() {
      noktalar.remove(id);
      yollar.removeWhere((y) => y['a'] == id || y['b'] == id);
      baslangic = hedef = null;
    });
    sakla();
    soyle('Nokta silindi');
  }

  /// Wi-Fi sinyallerinden hangi kayıtlı noktaya yakın olduğunu söyler.
  Future<void> dogrula() async {
    soyle('Konum kontrol ediliyor');
    final e = enBenzerNokta(await wifiTara(), noktalar);
    if (e == null) {
      soyle('Yeterli Wi-Fi verisi yok. Bu özellik kayıtta Wi-Fi alınan '
          'noktalarda çalışır.');
      return;
    }
    soyle('${noktalar[e.id]['ad']} noktasına yakınsın. '
        'Güven: ${e.guven}. Bu bir tahmindir.');
  }

  Future<void> haritadaAc() async {
    try {
      await Geolocator.requestPermission();
      final p = await Geolocator.getCurrentPosition();
      await launchUrl(Uri.parse('geo:${p.latitude},${p.longitude}'
          '?q=${p.latitude},${p.longitude}'));
    } catch (_) {
      soyle('Konum alınamadı');
    }
  }

  // ---- Rota kaydetme ----
  Future<(String, int?)?> noktaSor(bool kapiSor) {
    var ad = '';
    return showDialog<(String, int?)>(
      context: context,
      builder: (c) {
        void bitir(int? aci) => Navigator.pop(c, (ad.trim(), aci));
        return AlertDialog(
          scrollable: true,
          title: Text(kapiSor ? 'Buranın adı, kapı nerede?' : 'Başlangıç adı'),
          content: TextField(autofocus: true, onChanged: (v) => ad = v),
          actions: [
            if (kapiSor) ...[
              TextButton(onPressed: () => bitir(-90), child: const Text('Sağda')),
              TextButton(onPressed: () => bitir(90), child: const Text('Solda')),
              TextButton(onPressed: () => bitir(180), child: const Text('Önde')),
              TextButton(
                  onPressed: () => bitir(null), child: const Text('Köşe')),
            ] else
              TextButton(onPressed: () => bitir(0), child: const Text('Tamam')),
          ],
        );
      },
    );
  }

  Future<void> kayitBaslat() async {
    durakli = true;
    final c = await noktaSor(false);
    if (c != null) wifiSon = await wifiTara();
    durakli = false;
    if (c == null || c.$1.isEmpty) return;
    final id = sade(c.$1);
    final eski = noktalar[id];
    if (noktalar.isNotEmpty && eski?['kapidanBakis'] == null) {
      soyle('Kayıtlı bir kapıdan başlamalısın');
      return;
    }
    noktalar[id] ??= {'ad': c.$1, 'kapidanBakis': 0};
    if (eski == null) noktalar[id]['wifi'] = wifiSon;
    rota = [];
    donusBekliyor = false;
    merdivende = false;
    merdivenYonu = null;
    sor = false;
    adim = 0;
    bakis = (noktalar[id]['kapidanBakis'] as num).toDouble();
    sonNokta = id;
    soyle('Kayıt başladı. Sırtın kapıda dur, sonra yürü.');
  }

  Future<void> noktaKoy() async {
    if (merdivenYonu != null) {
      soyle('Merdiven bitti düğmesine bas');
      return;
    }
    if (adim == 0) {
      soyle('Önce yürü');
      return;
    }
    durakli = true;
    final c = await noktaSor(true);
    if (c != null) wifiSon = await wifiTara();
    durakli = false;
    if (c == null || c.$1.isEmpty || sonNokta == null) return;
    final id = sade(c.$1);
    if (id == sonNokta) return;
    final yon = ((bolumYonu / 90).round() * 90) % 360;
    noktalar[id] ??= <String, dynamic>{'ad': c.$1};
    if (wifiSon.isNotEmpty) noktalar[id]['wifi'] = wifiSon;
    if (c.$2 != null) noktalar[id]['kapidanBakis'] = (yon + c.$2!) % 360;
    yollar.add({'a': sonNokta, 'b': id, 'adim': adim, 'yon': yon});
    sonNokta = id;
    adim = 0;
    sakla();
    soyle('${c.$1} kaydedildi');
  }

  Future<void> sil() async {
    final evet = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Tüm harita silinsin mi?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Hayır')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Sil')),
        ],
      ),
    );
    if (evet != true) return;
    durdur();
    setState(() {
      noktalar = {};
      yollar = [];
      baslangic = hedef = null;
    });
    sakla();
  }

  void sonuc(bool oldu) {
    setState(() {
      sor = false;
      deneme++;
      if (oldu) basari++;
    });
    kayit?.setInt('deneme', deneme);
    kayit?.setInt('basari', basari);
  }

  // ---- Ekran ----
  // Her dokunuşta sıradaki yere geçer ve adını okur
  Widget secim(String etiket, String? deger, void Function(String) degisti) {
    final kapilar = noktalar.keys
        .where((k) => noktalar[k]['kapidanBakis'] != null)
        .toList();
    final yazi = '$etiket ${noktalar[deger]?['ad'] ?? 'seçilmedi'}';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(68)),
        onPressed: () {
          if (kapilar.isEmpty) return soyle('Bu haritada henüz yer yok');
          final k = kapilar[(kapilar.indexOf(deger ?? '') + 1) % kapilar.length];
          setState(() => degisti(k));
          tts.speak('$etiket ${noktalar[k]['ad']}');
        },
        child: Text(yazi, style: const TextStyle(fontSize: 22)),
      ),
    );
  }

  // ---- Üniversite ve harita paylaşımı ----
  Future<void> haritaIndir() async {
    final secilen = uni;
    try {
      final metin = await haritaGetir(secilen);
      final veri = jsonDecode(metin);
      if (secilen != uni) return;
      if ((veri['noktalar'] as Map).isEmpty) {
        soyle('Bu üniversitenin haritası henüz eklenmemiş');
        return;
      }
      await kayit!.setString('harita_$secilen', metin);
      await kayit!.setString('dis_$secilen', jsonEncode(veri['dis'] ?? {}));
      await kayit!.setInt('ref', veri['ref'] ?? 0);
      await yukle();
      soyle('Harita yüklendi');
    } catch (_) {
      soyle('Harita indirilemedi');
    }
  }

  Future<void> uniDegistir() async {
    durdur();
    final id = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const UniSecimi()));
    if (id == null) return;
    await kayit!.setString('uni', id);
    baslangic = hedef = null;
    await yukle();
    soyle(uniAd);
    if (noktalar.isEmpty) await haritaIndir();
  }

  String get uniAd => universiteler.firstWhere((u) => u.id == uni).ad;

  Future<void> disaAktar() async {
    await Clipboard.setData(ClipboardData(
        text: jsonEncode({
      'noktalar': noktalar,
      'yollar': yollar,
      'ref': kayit?.getInt('ref') ?? 0,
      'dis': jsonDecode(kayit?.getString('dis_$uni') ?? '{}'),
    })));
    soyle('Harita panoya kopyalandı');
  }

  Widget dugme(String yazi, VoidCallback is_) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: SizedBox(
          width: double.infinity,
          height: 68,
          child: FilledButton(
              onPressed: () => sesliBas(context, yazi, is_),
              child: Text(yazi, style: const TextStyle(fontSize: 22))),
        ),
      );

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Kampüs rehberi'),
            bottom: TabBar(
                onTap: (i) =>
                    tts.speak(['Yol tarifi', 'Harita kaydı', 'Yardımcı'][i]),
                tabs: const [
                  Tab(text: 'Yol'),
                  Tab(text: 'Kayıt'),
                  Tab(text: 'Yardımcı'),
                ]),
          ),
          bottomNavigationBar: SafeArea(
            child: SizedBox(
              height: 110,
              child: FilledButton(
                  onPressed: () => sesliBas(context, 'Konuş', dinle),
                  child: const Text('Konuş', style: TextStyle(fontSize: 32))),
            ),
          ),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                  '$mesaj${sonNokta != null || rota.isNotEmpty ? '\nAdım: $adim' : ''}',
                  style: const TextStyle(fontSize: 24)),
            ),
            Expanded(
              child: TabBarView(children: [
                // 1) Yol tarifi: yalnızca o an gereken düğmeler görünür
                ListView(padding: const EdgeInsets.all(16), children: [
                  if (rota.isEmpty) ...[
                    dugme('Üniversite: $uniAd', uniDegistir),
                    secim('Neredesin:', baslangic, (v) => baslangic = v),
                    secim('Nereye:', hedef, (v) => hedef = v),
                    dugme('Başla', basla),
                    dugme('Neredeyim? (Wi-Fi ile)', dogrula),
                    dugme('Dışarısı ve yardım', disariAc),
                  ] else ...[
                    dugme('Ne kadar kaldı?', () => soyle(kalanOzeti)),
                    if (donusBekliyor) dugme('Döndüm', yuru),
                    if (merdivende) dugme('Merdiven bitti', merdivenBitti),
                    dugme('Tekrar et', () => tts.speak(mesaj)),
                    dugme('Durdur', durdur),
                  ],
                  if (sor) ...[
                    dugme('Doğru yere vardım', () => sonuc(true)),
                    dugme('Yanlış yer', () => sonuc(false)),
                  ],
                ]),
                // 2) Harita kaydı
                ListView(padding: const EdgeInsets.all(16), children: [
                  if (sonNokta == null)
                    dugme('Kaydı başlat', kayitBaslat)
                  else ...[
                    if (merdivenYonu == null) ...[
                      dugme('Nokta koy', noktaKoy),
                      dugme('Merdiven: yukarı', () => merdivenBasla(true)),
                      dugme('Merdiven: aşağı', () => merdivenBasla(false)),
                    ] else
                      dugme('Merdiven bitti', merdivenBitti),
                    dugme('Kaydı bitir', durdur),
                  ],
                  ExpansionTile(
                    title: const Text('Araçlar'),
                    children: [
                      dugme('Haritayı güncelle', haritaIndir),
                      dugme('Haritayı paylaş', disaAktar),
                      dugme('Nokta sil', noktaSil),
                      dugme('Haritayı sil', sil),
                      dugme('Ölçüm: kaydeden', () => olc('ref')),
                      dugme('Ölçüm: kullanan', () => olc('ben')),
                    ],
                  ),
                  Text('Kayıtlı nokta: ${noktalar.length}'),
                  Text('Test: $deneme deneme, $basari başarılı'),
                ]),
                // 3) Yardım eden kişi için
                ListView(padding: const EdgeInsets.all(16), children: [
                  const Text('Yardım eden kişi için',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const Text('Aşağıdaki talimatı okuyup yanındaki kişiye '
                      'söyleyebilirsin. Uygulama bir tahmindir, ortamı sen '
                      'kontrol et.'),
                  const SizedBox(height: 12),
                  Text('Üniversite: $uniAd'),
                  Text('Başlangıç: ${noktalar[baslangic]?['ad'] ?? '-'}'),
                  Text('Hedef: ${noktalar[hedef]?['ad'] ?? '-'}'),
                  Text('Şu anki talimat: $mesaj',
                      style: const TextStyle(fontSize: 20)),
                  if (rota.isNotEmpty) Text('Kalan: $kalanOzeti'),
                  if (rota.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text('Rota:',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    for (var k = 0; k < rota.length; k++)
                      Text('${k == sira ? '▶ ' : ''}${k + 1}. '
                          '${noktalar[rota[k]['hedef']]?['ad']} '
                          '(${rota[k]['merdiven'] == true ? 'merdiven' : '${rota[k]['adim']} adım'})'),
                  ],
                  dugme('Neredeyim? (Wi-Fi ile)', dogrula),
                  dugme('Konumu haritada aç', haritadaAc),
                  dugme('Yardım: ara ya da konum gönder', disariAc),
                ]),
              ]),
            ),
          ]),
        ),
      );
}
