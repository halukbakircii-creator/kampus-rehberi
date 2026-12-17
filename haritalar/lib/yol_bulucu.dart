/// Dijkstra: kayıtlı yollardan en az adımlı rotayı bulur.
List<Map<String, dynamic>> yolBul(List<dynamic> yollar, String a, String b) {
    final mesafe = <String, int>{a: 0};
    final iz = <String, List<Map<String, dynamic>>>{a: []};
    final kalan = <String>{a};
    while (kalan.isNotEmpty) {
      final n = kalan.reduce((x, y) => mesafe[x]! <= mesafe[y]! ? x : y);
      if (n == b) return iz[n]!;
      kalan.remove(n);
      for (final y in yollar) {
        if (y['a'] != n && y['b'] != n) continue;
        final ters = y['b'] == n;
        final String k = ters ? y['a'] : y['b'];
        final m = mesafe[n]! + (y['adim'] as int);
        if (m < (mesafe[k] ?? 1 << 30)) {
          mesafe[k] = m;
          final yon = ((y['yon'] as num) + (ters ? 180 : 0)) % 360;
          final merdiven = y['merdiven'] == true;
          var giris = yon, cikis = yon;
          var cikar = y['yukari'] == true;
          if (merdiven) {
            giris = ters ? ((y['cikis'] as num) + 180) % 360 : y['yon'] as num;
            cikis = ters ? ((y['yon'] as num) + 180) % 360 : y['cikis'] as num;
            if (ters) cikar = !cikar;
          }
          iz[k] = [
            ...iz[n]!,
            {
              'hedef': k,
              'adim': y['adim'],
              'yon': giris,
              'cikis': cikis,
              'merdiven': merdiven,
              'yukari': cikar
            }
          ];
          kalan.add(k);
        }
      }
    }
    return [];
  }
