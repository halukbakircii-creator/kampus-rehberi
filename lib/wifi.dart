import 'package:wifi_scan/wifi_scan.dart';

/// Çevredeki en güçlü Wi-Fi sinyallerini okur: {MAC adresi: sinyal gücü}.
/// Android taramayı sınırladığı için sonuç birkaç saniye sürebilir.
Future<Map<String, int>> wifiTara() async {
  try {
    final tarayici = WiFiScan.instance;
    if (await tarayici.canStartScan(askPermissions: true) !=
        CanStartScan.yes) {
      return {};
    }
    await tarayici.startScan();
    await Future.delayed(const Duration(seconds: 3));
    if (await tarayici.canGetScannedResults(askPermissions: true) !=
        CanGetScannedResults.yes) {
      return {};
    }
    final liste = (await tarayici.getScannedResults())
      ..sort((a, b) => b.level.compareTo(a.level));
    return {for (final a in liste.take(10)) a.bssid: a.level};
  } catch (_) {
    return {};
  }
}

class Eslesme {
  Eslesme(this.id, this.fark);
  final String id;
  final double fark; // küçük olan daha iyi
  String get guven => fark < 8 ? 'yüksek' : (fark < 14 ? 'orta' : 'düşük');
}

/// Şimdiki sinyalleri kayıtlı noktalarınkiyle karşılaştırır.
Eslesme? enBenzerNokta(Map<String, int> simdi, Map<String, dynamic> noktalar) {
  Eslesme? en;
  for (final n in noktalar.entries) {
    final kayitli = n.value['wifi'];
    if (kayitli is! Map) continue;
    final ortak = simdi.keys.where(kayitli.containsKey).toList();
    if (ortak.length < 3) continue;
    final fark = ortak
            .map((k) => ((kayitli[k] as num) - simdi[k]!).abs())
            .reduce((a, b) => a + b) /
        ortak.length;
    if (en == null || fark < en.fark) en = Eslesme(n.key, fark);
  }
  return en;
}
