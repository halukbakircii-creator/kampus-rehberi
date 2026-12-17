import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'sesli.dart';
import 'universiteler.dart';

/// Yazarak ya da söyleyerek üniversite arar, seçilenin kimliğini döndürür.
class UniSecimi extends StatefulWidget {
  const UniSecimi({super.key});
  @override
  State<UniSecimi> createState() => _UniSecimiState();
}

class _UniSecimiState extends State<UniSecimi> {
  final stt = SpeechToText();
  final arama = TextEditingController();

  Future<void> dinle() async {
    if (!await stt.initialize()) return;
    await stt.listen(
      listenOptions: SpeechListenOptions(localeId: 'tr_TR'),
      onResult: (r) {
        if (r.finalResult && mounted) {
          setState(() => arama.text = r.recognizedWords);
        }
      },
    );
  }

  @override
  void dispose() {
    stt.cancel();
    arama.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aranan = slug(arama.text.replaceAll('Üniversitesi', ''));
    final sonuc = universiteler
        .where((u) => slug('${u.il} ${u.ad}').contains(aranan))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Üniversite seç')),
      body: Column(children: [
        TextField(
          controller: arama,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'İl ya da üniversite'),
        ),
        SizedBox(
          width: double.infinity,
          height: 80,
          child: FilledButton(
            onPressed: () => sesliBas(context, 'Söyleyerek ara', dinle),
            child: const Text('Söyleyerek ara'),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: sonuc.length,
            itemBuilder: (context, i) => ListTile(
              title: Text(sonuc[i].ad),
              subtitle: Text(sonuc[i].il),
              onTap: () => sesliBas(context, sonuc[i].ad,
                  () => Navigator.pop(context, sonuc[i].id)),
            ),
          ),
        ),
      ]),
    );
  }
}
