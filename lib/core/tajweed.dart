import 'package:flutter/material.dart' hide Icon, Icons;
import 'i18n.dart';
import 'quran.dart';

/// alquran.cloud "quran-tajweed" ka markup  [h:1[ٱ]  ->  rangeen text
class Tajweed {
  static final RegExp _re = RegExp(r'\[([a-z])(?::\d+)?\[([^\]]*)\]');

  static const Map<String, Color> colors = {
    'h': Color(0xFF9E9E9E),
    's': Color(0xFF9E9E9E),
    'l': Color(0xFF9E9E9E),
    'n': Color(0xFFFF8A00),
    'p': Color(0xFFFFB300),
    'm': Color(0xFFE53935),
    'o': Color(0xFFE53935),
    'q': Color(0xFF29B6F6),
    'c': Color(0xFF43A047),
    'f': Color(0xFF43A047),
    'w': Color(0xFF26A69A),
    'i': Color(0xFF00ACC1),
    'a': Color(0xFFAB47BC),
    'u': Color(0xFFAB47BC),
    'd': Color(0xFFAB47BC),
    'b': Color(0xFFAB47BC),
    'g': Color(0xFFEC407A),
  };

  static const legend = <List<Object>>[
    ['Madd (long) - normal / permissible', Color(0xFFFF8A00)],
    ['Madd (lazim / muttasil)', Color(0xFFE53935)],
    ['Qalqalah', Color(0xFF29B6F6)],
    ['Ikhfa', Color(0xFF43A047)],
    ['Iqlab / Idgham shafawi', Color(0xFF26A69A)],
    ['Idgham', Color(0xFFAB47BC)],
    ['Ghunnah', Color(0xFFEC407A)],
    ['Silent / lam shamsiyyah / hamza wasl', Color(0xFF9E9E9E)],
  ];

  static String plain(String raw) =>
      raw.replaceAllMapped(_re, (m) => m.group(2) ?? '');

  /// Surah (1 aur 9 ke ilawa) ki pehli ayat se Bismillah hatata hai (agar maujood ho)
  static String stripBismillah(String raw) {
    final w = raw.split(' ');
    if (w.length <= 4) return raw;
    if (Quran.norm(plain(w[0])) != 'بسم') return raw;
    return w.sublist(4).join(' ');
  }

  static List<InlineSpan> spans(String raw) {
    final out = <InlineSpan>[];
    var last = 0;
    for (final m in _re.allMatches(raw)) {
      if (m.start > last) out.add(TextSpan(text: raw.substring(last, m.start)));
      final c = colors[m.group(1)];
      out.add(TextSpan(
          text: m.group(2), style: c == null ? null : TextStyle(color: c)));
      last = m.end;
    }
    if (last < raw.length) out.add(TextSpan(text: raw.substring(last)));
    return out;
  }

  static void showLegend(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Tajweed colours'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 18)),
                const SizedBox(height: 12),
                for (final l in legend)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                              color: l[1] as Color, shape: BoxShape.circle)),
                      const SizedBox(width: 12),
                      Expanded(child: Text(tr(l[0] as String))),
                    ]),
                  ),
              ]),
        ),
      ),
    );
  }
}
