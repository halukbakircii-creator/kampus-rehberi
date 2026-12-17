import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'osm.dart';
import 'sesli.dart';

class Disari extends StatefulWidget {
  const Disari(this.uni, {super.key});
  final String uni;
  @override
  State<Disari> createState() => _DisariState();
}

class _DisariState extends State<Disari> {
  final tts = FlutterTts();
  StreamSubscription<Position>? akis;
  SharedPreferences? kayit;
  Map<String, dynamic> rotalar = {};
  Position? konum;
  List<Yer> yerler = [];
  bool mesgul = false; // sunucuya üst üste istek gitmesin
  List<dynamic> yol = [], yeni = [];
  int sira = 0;
  String ad = '', numara = '', mesaj = 'Konum bekleniyor';
  DateTime sonSoz = DateTime(2000);

  @override
  void initState() {
    super.initState();
    tts.setLanguage('tr-TR');
    hazirla();
  }

  Future<void> hazirla() async {
    kayit = await SharedPreferences.getInstance();
    rotalar = jsonDecode(kayit!.getString('dis_${widget.uni}') ?? '{}');
    numara = kayit!.getString('numara') ?? '';
    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (!mounted) return;
    if (!await Geolocator.isLocationServiceEnabled() ||
        izin == LocationPermission.denied ||
        izin == LocationPermission.deniedForever) {
      soyle('Konumu ve konum iznini aç');
      return;
    }
    akis = Geolocator.getPositionStream(
      locationSettings:
          const LocationSettings(accuracy: LocationAccuracy.bestForNavigation),
    ).listen(yeniKonum);
    soyle('Dış mekân hazır');
  }

  @override
  void dispose() {
    akis?.cancel();
    tts.stop();
    super.dispose();
  }

  void soyle(String s) {
    if (!mounted) return;
    setState(() => mesaj = s);
    tts.speak(s);
  }

  void yeniKonum(Position p) {
    konum = p;
    if (yol.isEmpty) return;
    final h = yol[sira];
    final m = Geolocator.distanceBetween(p.latitude, p.longitude, h[0], h[1]);
    if (m < max(6.0, min(p.accuracy, 12.0))) {
      sira++;
      // Sık aralıklı noktalardan yakında olanları birlikte geç
      while (sira < yol.length - 1 &&
          Geolocator.distanceBetween(
                  p.latitude, p.longitude, yol[sira][0], yol[sira][1]) <
              6) {
        sira++;
      }
      if (sira >= yol.length) {
        yol = [];
        soyle('Hedefin yakınındasın. Kontrol et.');
      }
      return;
    }
    if (DateTime.now().difference(sonSoz).inSeconds < 8) return;
    sonSoz = DateTime.now();
    var tarif = 'yürümeye devam et';
    if (p.speed > 0.5) {
      final b =
          Geolocator.bearingBetween(p.latitude, p.longitude, h[0], h[1]);
      final fark = (b - p.heading + 540) % 360 - 180;
      if (fark.abs() > 135) {
        tarif = 'arkana dön';
      } else if (fark.abs() > 30) {
        tarif = fark > 0 ? 'sağa yönel' : 'sola yönel';
      }
    }
    final zayif = p.accuracy > 15 ? 'Konum zayıf. ' : '';
    soyle('$zayif${m.round()} metre, $tarif');
  }

  Future<void> osm(Future<void> Function(Position) is_) async {
    final p = konum;
    if (p == null) return soyle('Konum bekleniyor');
    if (mesgul) return;
    mesgul = true;
    soyle('Aranıyor');
    try {
      await is_(p);
    } catch (_) {
      soyle('Bulunamadı. İnterneti kontrol et.');
    } finally {
      mesgul = false;
    }
  }

  Future<void> yerleriBul() => osm((p) async {
        final bulunan = await yakindakiYerler(p.latitude, p.longitude);
        if (!mounted) return;
        setState(() => yerler = bulunan);
        soyle('${bulunan.length} yer bulundu');
      });

  Future<void> yereGit(Yer yer) => osm((p) async {
        final rota = await yuruyusRotasi(p.latitude, p.longitude, yer);
        if (!mounted) return;
        yol = rota;
        sira = 0;
        soyle('${yer.ad} rotası başladı. Kaldırım, merdiven ve engeller '
            'bu haritada eksik olabilir.');
      });

  Future<String?> yaz(String baslik) {
    var v = '';
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(baslik),
        content: TextField(autofocus: true, onChanged: (x) => v = x),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, v.trim()),
              child: const Text('Tamam')),
        ],
      ),
    );
  }

  void noktaEkle() {
    final p = konum;
    if (ad.isEmpty || p == null || p.accuracy > 20) {
      soyle('Rota başlat ya da iyi konum bekle');
      return;
    }
    yeni.add([p.latitude, p.longitude]);
    soyle('${yeni.length}. nokta eklendi');
  }

  void kaydet() {
    if (ad.isEmpty || yeni.length < 2) {
      soyle('En az iki nokta gerekli');
      return;
    }
    rotalar[ad] = yeni;
    kayit?.setString('dis_${widget.uni}', jsonEncode(rotalar));
    ad = '';
    yeni = [];
    soyle('Rota kaydedildi');
  }

  Future<void> yardim(bool mesajla) async {
    if (numara.isEmpty) {
      numara = await yaz('Yakınının telefon numarası') ?? '';
      if (numara.isEmpty) return;
      kayit?.setString('numara', numara);
    }
    final p = konum;
    final yer = p == null
        ? ''
        : ' https://maps.google.com/?q=${p.latitude},${p.longitude}';
    await launchUrl(mesajla
        ? Uri.parse(
            'sms:$numara?body=${Uri.encodeComponent('Yardıma ihtiyacım var.$yer')}')
        : Uri(scheme: 'tel', path: numara));
  }

  Widget dugme(String yazi, VoidCallback is_) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
          onPressed: () => sesliBas(context, yazi, is_),
          child: Text(yazi, style: const TextStyle(fontSize: 20)),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Dış mekân ve yardım')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text(mesaj, style: const TextStyle(fontSize: 24)),
          dugme('Yardım: ara', () => yardim(false)),
          dugme('Yardım: konum mesajı', () => yardim(true)),
          dugme('Yakındaki yerleri bul', yerleriBul),
          for (final y in yerler) dugme(y.ad, () => yereGit(y)),
          if (yerler.isNotEmpty)
            const Text('Harita verisi © OpenStreetMap katkıcıları'),
          for (final r in rotalar.entries) ...[
            dugme('Git: ${r.key}', () {
              yol = List.from(r.value);
              sira = 0;
              soyle('${r.key} rotası başladı');
            }),
            dugme('Dönüş: ${r.key}', () {
              yol = List.from(r.value.reversed);
              sira = 0;
              soyle('Dönüş başladı');
            }),
          ],
          dugme('Durdur', () {
            yol = [];
            soyle('Durduruldu');
          }),
          const Divider(height: 32),
          dugme('Yeni dış rota', () async {
            ad = await yaz('Rota adı') ?? '';
            yeni = [];
          }),
          dugme('Buraya nokta ekle', noktaEkle),
          dugme('Rotayı kaydet', kaydet),
        ]),
      );
}
