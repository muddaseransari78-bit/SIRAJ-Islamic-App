import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/i18n.dart';
import '../core/quran.dart';
import '../core/quran_api.dart';
import '../core/ui.dart';

/// Mushaf-style reader: Page / Hizb / Ruku / Manzil - swipe for next/previous
class RangeReader extends StatefulWidget {
  final String type, title;
  final int total, start;
  const RangeReader(
      {super.key,
      required this.type,
      required this.title,
      required this.total,
      required this.start});
  @override
  State<RangeReader> createState() => _RangeReaderState();
}

class _RangeReaderState extends State<RangeReader> {
  late final PageController _pc = PageController(initialPage: widget.start - 1);
  late int _cur = widget.start - 1;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: Text('${widget.title} ${_cur + 1} / ${widget.total}')),
      body: AppBg(
        child: PageView.builder(
          controller: _pc,
          reverse: true,
          itemCount: widget.total,
          onPageChanged: (i) => setState(() => _cur = i),
          itemBuilder: (_, i) => _RangePage(type: widget.type, n: i + 1),
        ),
      ),
    );
  }
}

class _RangePage extends StatelessWidget {
  final String type;
  final int n;
  const _RangePage({required this.type, required this.n});

  static String _ar(int n) {
    const d = '٠١٢٣٤٥٦٧٨٩';
    return '$n'.split('').map((c) => d[int.parse(c)]).join();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<List<int>>>(
      future: QuranApi.range(type, n),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
              child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('${snap.error}'.replaceFirst('Exception: ', ''),
                      textAlign: TextAlign.center)));
        }
        final items = snap.data!;
        final widgets = <Widget>[];
        var spans = <InlineSpan>[];
        void flush() {
          if (spans.isEmpty) return;
          widgets.add(Text.rich(TextSpan(children: spans),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 26, height: 2.1)));
          spans = <InlineSpan>[];
        }

        int? lastSurah;
        for (final it in items) {
          final s = it[0], a = it[1];
          if (s != lastSurah && a == 1) {
            flush();
            widgets.add(Container(
              margin: EdgeInsets.symmetric(vertical: 12),
              padding: EdgeInsets.symmetric(vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.cs.primary.withOpacity(.15),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.cs.primary.withOpacity(.5)),
              ),
              child: Text('${tr('Surah')} $s  |  ${Quran.name(s)}',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: context.cs.primary)),
            ));
            if (s != 1 && s != 9) {
              widgets.add(Text(Quran.bismillah,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontSize: 26, height: 2, color: context.cs.primary)));
            }
          }
          lastSurah = s;
          final list = Quran.ayahs(s);
          if (a - 1 < list.length) {
            spans.add(TextSpan(text: '${list[a - 1]} '));
            spans.add(TextSpan(
                text: '﴿${_ar(a)}﴾ ',
                style: TextStyle(color: context.cs.primary, fontSize: 22)));
          }
        }
        flush();
        return ListView(
          padding: EdgeInsets.fromLTRB(18, 8, 18, 40),
          children: [
            ...widgets,
            SizedBox(height: 10),
            Center(
                child: Text(tr('Mushaf view  |  swipe to turn the page'),
                    style: TextStyle(color: context.muted, fontSize: 11))),
          ],
        );
      },
    );
  }
}
