import 'dart:convert';
import 'dart:io';

// KULLANICI yerine GitHub kullanıcı adını yaz
const _depo =
    'https://raw.githubusercontent.com/KULLANICI/kampus-rehberi/main/haritalar';

Future<String> haritaGetir(String uni) async {
  final istemci = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final istek = await istemci.getUrl(Uri.parse('$_depo/$uni.json'));
    final cevap = await istek.close();
    if (cevap.statusCode != 200) throw const HttpException('Harita yok');
    return await cevap.transform(utf8.decoder).join();
  } finally {
    istemci.close();
  }
}
