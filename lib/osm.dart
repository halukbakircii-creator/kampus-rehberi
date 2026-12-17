import 'dart:convert';
import 'dart:io';

/// OpenStreetMap verisi © OpenStreetMap katkıcıları (ODbL).
/// Ücretsiz sunucular: hafif kullan, saniyede en fazla bir istek.
const _kimlik = 'KampusRehberi/1.0 (github.com/halukbakircii-creator/kampus-rehberi)';

class Yer {
  Yer(this.ad, this.enlem, this.boylam);
  final String ad;
  final double enlem, boylam;
}

Future<dynamic> _getir(Uri adres) async {
  final istemci = HttpClient()
    ..userAgent = _kimlik
    ..connectionTimeout = const Duration(seconds: 10);
  try {
    final cevap = await (await istemci.getUrl(adres))
        .close()
        .timeout(const Duration(seconds: 30));
    if (cevap.statusCode != 200) throw const HttpException('Sunucu hatası');
    return jsonDecode(await cevap.transform(utf8.decoder).join());
  } finally {
    istemci.close();
  }
}

/// 700 metre içindeki adı olan binalar ve hizmet noktaları.
Future<List<Yer>> yakindakiYerler(double enlem, double boylam) async {
  final alan = '(around:700,$enlem,$boylam)';
  final veri = await _getir(Uri.https('overpass-api.de', '/api/interpreter', {
    'data': '[out:json][timeout:25];(nwr$alan[building][name];'
        'nwr$alan[amenity][name];);out center 60;',
  }));
  final yerler = <String, Yer>{};
  for (final e in veri['elements']) {
    final m = e['center'] ?? e;
    final String ad = e['tags']['name'];
    yerler[ad] =
        Yer(ad, (m['lat'] as num).toDouble(), (m['lon'] as num).toDouble());
  }
  return yerler.values.toList()..sort((a, b) => a.ad.compareTo(b.ad));
}

/// Yürüme rotası: [enlem, boylam] noktaları.
Future<List<List<double>>> yuruyusRotasi(
    double enlem, double boylam, Yer hedef) async {
  final veri = await _getir(Uri.parse(
      'https://routing.openstreetmap.de/routed-foot/route/v1/foot/'
      '$boylam,$enlem;${hedef.boylam},${hedef.enlem}'
      '?overview=full&geometries=geojson'));
  return [
    for (final n in veri['routes'][0]['geometry']['coordinates'])
      [(n[1] as num).toDouble(), (n[0] as num).toDouble()]
  ];
}
