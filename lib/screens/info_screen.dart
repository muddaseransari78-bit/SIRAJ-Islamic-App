import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/i18n.dart';
import '../core/ui.dart';

/// About / Privacy / Terms / Contact - text from the web app translations (en/ur/ar)
class InfoScreen extends StatelessWidget {
  final String page; // about | privacy | terms | contact
  const InfoScreen({super.key, required this.page});

  static const _blocks = <String, List<String>>{
    'about': ['p1', 'h1', 'p2', 'h2', 'p3', 'h3', 'p4'],
    'privacy': [
      'p0',
      'h1',
      'p1',
      'h2',
      'p2',
      'h3',
      'p3',
      'h4',
      'p4',
      'h5',
      'p5',
      'h6',
      'p6'
    ],
    'terms': ['p0', 'h1', 'p1', 'h2', 'p2', 'h3', 'p3', 'h4', 'p4'],
    'contact': ['p1', 'p2'],
  };

  @override
  Widget build(BuildContext context) {
    final blocks = _blocks[page] ?? const <String>[];
    return Scaffold(
      appBar: AppBar(title: Text(tr('info.$page.title'))),
      body: AppBg(
        child: ListView(padding: EdgeInsets.all(20), children: [
          FadeSlide(
            child: SCard(
              padding: EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('info.$page.title'),
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: context.cs.primary)),
                    const SizedBox(height: 10),
                    for (final b in blocks)
                      Padding(
                        padding: EdgeInsets.only(
                            top: b.startsWith('h') ? 14 : 4, bottom: 4),
                        child: Text(tr('info.$page.$b'),
                            style: b.startsWith('h')
                                ? const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w800)
                                : TextStyle(color: context.muted, height: 1.6)),
                      ),
                  ]),
            ),
          ),
        ]),
      ),
    );
  }
}
