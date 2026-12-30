import 'auth_screen.dart';
import '../core/i18n.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:flutter/services.dart';
import '../core/db.dart';
import '../core/quran.dart';
import '../core/quran_audio.dart';
import '../core/quran_api.dart';
import '../core/tajweed.dart';
import '../core/ui.dart';

class SurahReader extends StatefulWidget {
  final int surah;
  final int? ayah;
  final bool autoPlay;
  const SurahReader(
      {super.key, required this.surah, this.ayah, this.autoPlay = false});
  @override
  State<SurahReader> createState() => _SurahReaderState();
}

class _SurahReaderState extends State<SurahReader> {
  static const reciters = QuranAudio.reciters;

  final _scroll = ScrollController();
  late final List<GlobalKey> _keys =
      List<GlobalKey>.generate(Quran.count(widget.surah), (_) => GlobalKey());
  double _font = 28;
  int _lastScrolled = 0;

  // The audio lives in QuranAudio (outside this page), so it keeps playing after Back.
  int? get _playing =>
      QuranAudio.isPlaying(widget.surah) ? QuranAudio.ayah : null;
  bool get _paused => QuranAudio.paused;
  String get _reciter => QuranAudio.reciter;

  void _audioChanged() {
    if (!mounted) return;
    final p = _playing;
    if (p != null && p != _lastScrolled) {
      _lastScrolled = p;
      _scrollTo(p, .25);
    }
    setState(() {});
  }

  String _edition = 'off';
  List<String>? _trans;
  bool _taj = false;
  List<String>? _tajText;

  @override
  void initState() {
    super.initState();
    QuranAudio.tick.addListener(_audioChanged);
    if (!Db.isGuest)
      Db.user.get().then((d) {
        final e = d.data()?['trans'];
        if (e is String && e != 'off' && mounted) _setEdition(e, save: false);
      }).catchError((_) {});
    final a = widget.ayah;
    if (a != null && a > 1)
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(a, .0));
    if (widget.autoPlay)
      WidgetsBinding.instance.addPostFrameCallback((_) => _playAyah(a ?? 1));
  }

  @override
  void dispose() {
    QuranAudio.tick.removeListener(_audioChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _scrollTo(int a, double align) {
    if (a - 1 >= _keys.length) return;
    final c = _keys[a - 1].currentContext;
    if (c != null) {
      Scrollable.ensureVisible(c,
          alignment: align,
          duration: Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic);
    }
  }

  Future<void> _playAyah(int a) async {
    _lastScrolled = a;
    _scrollTo(a, .25);
    final ok = await QuranAudio.play(widget.surah, a);
    if (!ok && mounted)
      context.toast(
          tr('Audio could not play. Please check your internet connection.'));
  }

  Future<void> _setEdition(String e, {bool save = true}) async {
    setState(() {
      _edition = e;
      if (e == 'off') _trans = null;
    });
    if (save) Db.saveSettings({'trans': e});
    if (e == 'off') return;
    try {
      final t = await QuranApi.translation(widget.surah, e);
      if (mounted && _edition == e) setState(() => _trans = t);
    } catch (err) {
      if (mounted)
        context.toast(tr(
            'The translation could not be loaded. Please check your internet connection.'));
    }
  }

  Future<void> _saveProgress(int a) async {
    if (Db.isGuest) return;
    try {
      final ref = Db.col('readProgress').doc('${widget.surah}');
      final d = await ref.get();
      final cur = (d.data()?['ayah'] as num?)?.toInt() ?? 0;
      if (a > cur)
        await ref.set({
          'surah': widget.surah,
          'ayah': a,
          'total': Quran.count(widget.surah)
        });
    } catch (_) {}
  }

  Future<void> _toggleComplete() async {
    if (!await ensureLogin(context)) return;
    try {
      final ref = Db.col('readProgress').doc('${widget.surah}');
      final d = await ref.get();
      final done = d.data()?['completed'] == true;
      if (done) {
        await ref.set({
          'surah': widget.surah,
          'ayah': 0,
          'total': Quran.count(widget.surah),
          'completed': false
        });
      } else {
        await ref.set({
          'surah': widget.surah,
          'ayah': Quran.count(widget.surah),
          'total': Quran.count(widget.surah),
          'completed': true
        });
      }
      if (mounted)
        context.toast(done
            ? tr('Completion mark removed')
            : tr('Surah marked as complete'));
    } catch (_) {}
  }

  Future<void> _toggleTaj() async {
    if (_taj) {
      setState(() => _taj = false);
      return;
    }
    try {
      final t = await QuranApi.tajweed(widget.surah);
      if (!mounted) return;
      setState(() {
        _tajText = t;
        _taj = true;
      });
      Tajweed.showLegend(context);
    } catch (_) {
      if (mounted)
        context.toast(tr(
            'Tajweed could not be loaded. Please check your internet connection.'));
    }
  }

  Widget _arabic(int i, String plain) {
    final style = TextStyle(fontSize: _font, height: 2.0);
    if (_taj && _tajText != null && i < _tajText!.length) {
      var raw = _tajText![i];
      if (i == 0 && widget.surah != 1 && widget.surah != 9)
        raw = Tajweed.stripBismillah(raw);
      return Text.rich(TextSpan(children: Tajweed.spans(raw)),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
          style: style);
    }
    return Text(plain,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: style);
  }

  void _countRead([int? a]) {
    if (Db.isGuest) return;
    if (a != null) _saveProgress(a);
    Db.col('activity').doc(Db.today()).set(
        {'reads': FieldValue.increment(1), 'date': Db.today()},
        SetOptions(merge: true));
  }

  Future<void> _togglePlay() async {
    if (_playing == null) {
      await _playAyah(widget.ayah ?? 1);
    } else {
      await QuranAudio.toggle();
    }
  }

  Future<void> _stop() => QuranAudio.stop();

  String _id(int a) => '${widget.surah}_$a';

  Future<void> _toggleBookmark(int a, bool has) async {
    if (!await ensureLogin(context)) return;
    final ref = Db.col('bookmarks').doc(_id(a));
    if (has) {
      await ref.delete();
    } else {
      await ref.set({
        'surah': widget.surah,
        'ayah': a,
        'text': Quran.ayahs(widget.surah)[a - 1],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  void _sheet(int a, bool has) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.cs.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(height: 8),
          Text('${Quran.name(widget.surah)}  |  ${tr('Ayah')} $a',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          SizedBox(height: 8),
          ListTile(
            leading: Icon(Icons.play_circle_outline),
            title: Text(tr('Play from here')),
            onTap: () {
              Navigator.pop(ctx);
              _playAyah(a);
            },
          ),
          ListTile(
            leading:
                Icon(has ? Icons.bookmark_remove : Icons.bookmark_add_outlined),
            title: Text(has ? 'Remove bookmark' : 'Add bookmark'),
            onTap: () async {
              Navigator.pop(ctx);
              await _toggleBookmark(a, has);
            },
          ),
          ListTile(
            leading: Icon(Icons.flag_outlined),
            title: Text(tr('Mark as last read')),
            onTap: () async {
              Navigator.pop(ctx);
              if (!await ensureLogin(context)) return;
              await Db.user.set({
                'lastRead': {'surah': widget.surah, 'ayah': a}
              }, SetOptions(merge: true));
              _countRead(a);
              if (mounted) context.toast(tr('Saved as last read'));
            },
          ),
          ListTile(
            leading: Icon(Icons.copy),
            title: Text(tr('Copy ayah')),
            onTap: () async {
              Navigator.pop(ctx);
              await Clipboard.setData(
                  ClipboardData(text: Quran.ayahs(widget.surah)[a - 1]));
              if (mounted) context.toast(tr('Copied'));
            },
          ),
        ]),
      ),
    );
  }

  void _fontSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.cs.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('Font size'),
                style: TextStyle(fontWeight: FontWeight.w800)),
            Slider(
              min: 20,
              max: 44,
              divisions: 12,
              value: _font,
              label: _font.round().toString(),
              onChanged: (v) {
                setS(() => _font = v);
                setState(() {});
              },
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ayahs = Quran.ayahs(widget.surah);
    final showBism = widget.surah != 1 && widget.surah != 9;
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.surah}. ${Quran.name(widget.surah)}'),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.record_voice_over_outlined),
            tooltip: tr('Reciter'),
            onSelected: (v) => QuranAudio.setReciter(v),
            itemBuilder: (_) => [
              for (final e in reciters.entries)
                CheckedPopupMenuItem<String>(
                    value: e.key,
                    checked: _reciter == e.key,
                    child: Text(e.value)),
            ],
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.translate),
            tooltip: tr('Translation'),
            onSelected: _setEdition,
            itemBuilder: (_) => [
              for (final e in QuranApi.editions.entries)
                CheckedPopupMenuItem<String>(
                    value: e.key,
                    checked: _edition == e.key,
                    child: Text(e.value)),
            ],
          ),
          IconButton(
              icon: Icon(Icons.check_circle_outline),
              tooltip: tr('Mark surah complete'),
              onPressed: _toggleComplete),
          IconButton(
              icon: Icon(_taj ? Icons.palette : Icons.palette_outlined),
              tooltip: tr('Tajweed'),
              onPressed: _toggleTaj),
          IconButton(icon: Icon(Icons.text_fields), onPressed: _fontSheet),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _togglePlay,
        icon:
            Icon(_playing != null && !_paused ? Icons.pause : Icons.play_arrow),
        label: Text(_playing == null
            ? tr('Listen')
            : (_paused ? tr('Resume') : '${tr('Ayah')} $_playing')),
      ),
      bottomNavigationBar: _playing == null
          ? null
          : Container(
              decoration: BoxDecoration(
                color: context.cs.surface.withOpacity(.94),
                border: Border(
                    top: BorderSide(color: context.cs.primary.withOpacity(.4))),
              ),
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: SafeArea(
                child: Row(children: [
                  Aura(
                      color: context.cs.primary,
                      blur: 16,
                      child: Icon(Icons.graphic_eq, color: context.cs.primary)),
                  SizedBox(width: 10),
                  Expanded(
                      child: Text(
                          '${reciters[_reciter]} | ${tr('Ayah')} $_playing',
                          overflow: TextOverflow.ellipsis)),
                  IconButton(
                      onPressed: _stop, icon: Icon(Icons.stop_circle_outlined)),
                ]),
              ),
            ),
      body: AppBg(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.isGuest
              ? const Stream<QuerySnapshot<Map<String, dynamic>>>.empty()
              : Db.col('bookmarks')
                  .where('surah', isEqualTo: widget.surah)
                  .snapshots(),
          builder: (context, snap) {
            final marked = <int>{
              for (final d in snap.data?.docs ??
                  <QueryDocumentSnapshot<Map<String, dynamic>>>[])
                if (d.data()['ayah'] is int) d.data()['ayah'] as int,
            };
            return SingleChildScrollView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(16, 4, 16, 96),
              child: Column(children: [
                Reveal(
                  from: RevealFrom.zoom,
                  child: Container(
                    margin: EdgeInsets.only(top: 8, bottom: 6),
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [context.th.accentBright, context.th.accent]),
                      boxShadow: [
                        BoxShadow(
                            color: context.th.accent.withOpacity(.4),
                            blurRadius: 20,
                            offset: Offset(0, 8))
                      ],
                    ),
                    child: Row(children: [
                      Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: context.th.onAccent.withOpacity(.16),
                            borderRadius: BorderRadius.circular(18)),
                        child: Text('${widget.surah}',
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: context.th.onAccent)),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(Quran.name(widget.surah),
                                  style: TextStyle(
                                      fontFamily: 'serif',
                                      fontSize: 25,
                                      color: context.th.onAccent)),
                              Text('${ayahs.length} ${tr('Ayahs')}',
                                  style: TextStyle(
                                      color: context.th.onAccent
                                          .withOpacity(.85))),
                            ]),
                      ),
                      Icon(Icons.menu_book_rounded,
                          color: context.th.onAccent.withOpacity(.7), size: 34),
                    ]),
                  ),
                ),
                if (showBism)
                  FadeSlide(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Text(Quran.bismillah,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: _font,
                              color: context.cs.primary,
                              height: 1.9)),
                    ),
                  ),
                for (int i = 0; i < ayahs.length; i++)
                  Padding(
                    key: _keys[i],
                    padding: EdgeInsets.only(bottom: 10),
                    child: StageFocus(
                      focused: _playing == i + 1,
                      anyFocus: _playing != null,
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: _playing == i + 1
                              ? [
                                  BoxShadow(
                                      color:
                                          context.cs.primary.withOpacity(.45),
                                      blurRadius: 18)
                                ]
                              : [],
                        ),
                        child: SCard(
                          onTap: () => _sheet(i + 1, marked.contains(i + 1)),
                          padding: EdgeInsets.fromLTRB(14, 12, 14, 16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor:
                                        context.cs.primary.withOpacity(.18),
                                    child: Text('${i + 1}',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: context.cs.primary,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                  Spacer(),
                                  if (_playing == i + 1)
                                    Icon(Icons.volume_up,
                                        color: context.cs.primary, size: 20),
                                  SizedBox(width: 8),
                                  AnimatedSwitcher(
                                    duration: Duration(milliseconds: 250),
                                    transitionBuilder: (c, a) =>
                                        ScaleTransition(scale: a, child: c),
                                    child: Icon(
                                      marked.contains(i + 1)
                                          ? Icons.bookmark
                                          : Icons.bookmark_border,
                                      key: ValueKey(marked.contains(i + 1)),
                                      color: marked.contains(i + 1)
                                          ? context.cs.primary
                                          : context.muted,
                                    ),
                                  ),
                                ]),
                                SizedBox(height: 10),
                                _arabic(i, ayahs[i]),
                                if (_trans != null && i < _trans!.length) ...[
                                  SizedBox(height: 8),
                                  Text(_trans![i],
                                      textDirection: _edition.startsWith('ur')
                                          ? TextDirection.rtl
                                          : TextDirection.ltr,
                                      textAlign: _edition.startsWith('ur')
                                          ? TextAlign.right
                                          : TextAlign.left,
                                      style: TextStyle(
                                          fontSize: _edition.startsWith('ur')
                                              ? 19
                                              : 15,
                                          height: 1.7,
                                          color: context.muted)),
                                ],
                              ]),
                        ),
                      ),
                    ),
                  ),
                SizedBox(height: 12),
                Text(tr('Text: Tanzil.net (Uthmani) | Audio: everyayah.com'),
                    style: TextStyle(color: context.muted, fontSize: 11)),
              ]),
            );
          },
        ),
      ),
    );
  }
}
