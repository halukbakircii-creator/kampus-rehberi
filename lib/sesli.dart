import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

final _tts = FlutterTts()..setLanguage('tr-TR');
String _son = '';
DateTime _zaman = DateTime(2000);

/// TalkBack kapalıyken: ilk dokunuş adı okur, ikinci dokunuş çalıştırır.
void sesliBas(BuildContext context, String ad, VoidCallback calistir) {
  final simdi = DateTime.now();
  if (MediaQuery.of(context).accessibleNavigation ||
      (_son == ad && simdi.difference(_zaman).inSeconds < 4)) {
    _son = '';
    _tts.stop();
    calistir();
  } else {
    _son = ad;
    _zaman = simdi;
    _tts.speak(ad);
  }
}
