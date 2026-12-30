import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:flutter/services.dart';
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/prefs.dart';
import '../core/ui.dart';

class _Dhikr {
  final String en, ar;
  final int target;
  final bool custom;
  const _Dhikr(this.en, this.ar, this.target, {this.custom = false});
  Map<String, dynamic> toJson() => {'en': en, 'ar': ar, 'target': target};
}

const _base = <_Dhikr>[
  const _Dhikr('SubhanAllah', 'سُبْحَانَ ٱللَّٰهِ', 33),
  const _Dhikr('Alhamdulillah', 'ٱلْحَمْدُ لِلَّٰهِ', 33),
  const _Dhikr('Allahu Akbar', 'ٱللَّٰهُ أَكْبَرُ', 34),
  const _Dhikr('La ilaha illallah', 'لَا إِلَٰهَ إِلَّا ٱللَّٰهُ', 100),
  const _Dhikr('Astaghfirullah', 'أَسْتَغْفِرُ ٱللَّٰهَ', 100),
  const _Dhikr('Durood Shareef', 'ٱللَّٰهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ', 100),
];

class TasbeehTab extends StatefulWidget {
  const TasbeehTab({super.key});
  @override
  State<TasbeehTab> createState() => _TasbeehTabState();
}

class _TasbeehTabState extends State<TasbeehTab> {
  int _idx = 0, _count = 0, _rounds = 0, _pending = 0;
  bool _down = false;
  Timer? _saver;

  static const _kCustom = 'custom_dhikr';
  List<_Dhikr> _custom = [];
  final Map<String, int> _over = {}; // changed targets (this session)

  List<_Dhikr> get _list => [..._base, ..._custom];
  _Dhikr get _d => _list[_idx.clamp(0, _list.length - 1)];
  int get _target => _over[_d.en] ?? _d.target;

  @override
  void initState() {
    super.initState();
    _loadCustom();
  }

  void _loadCustom() {
    try {
      _custom = [
        for (final raw in Prefs.getList(_kCustom))
          () {
            final m = jsonDecode(raw) as Map;
            return _Dhikr(
                '${m['en']}', '${m['ar'] ?? ''}', (m['target'] as num).toInt(),
                custom: true);
          }()
      ];
    } catch (_) {
      _custom = [];
    }
  }

  Future<void> _saveCustom() => Prefs.setList(
      _kCustom, [for (final d in _custom) jsonEncode(d.toJson())]);

  Future<void> _addCustom() async {
    final name = TextEditingController();
    final ar = TextEditingController();
    final target = TextEditingController(text: '100');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cs.surface,
        title: Text(tr('Custom tasbeeh')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: name,
                autofocus: true,
                decoration: InputDecoration(
                    labelText: tr('Name (for example Hasbunallah)'))),
            const SizedBox(height: 12),
            TextField(
                controller: ar,
                textDirection: TextDirection.rtl,
                decoration:
                    InputDecoration(labelText: tr('Arabic text (optional)'))),
            const SizedBox(height: 12),
            TextField(
                controller: target,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: tr('Target count'))),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('Save'))),
        ],
      ),
    );
    final n = name.text.trim();
    final t = int.tryParse(target.text.trim()) ?? 0;
    if (ok != true || n.isEmpty || t < 1) return;
    _flush();
    setState(() {
      _custom = [
        ..._custom,
        _Dhikr(n, ar.text.trim(), t.clamp(1, 100000), custom: true)
      ];
      _idx = _base.length + _custom.length - 1;
      _count = 0;
      _rounds = 0;
    });
    await _saveCustom();
  }

  Future<void> _deleteCustom(int listIndex) async {
    final d = _list[listIndex];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cs.surface,
        title: Text('${tr('Delete')} "${d.en}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('Delete'))),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      _custom = _custom.where((x) => x != d).toList();
      _idx = 0;
      _count = 0;
      _rounds = 0;
    });
    await _saveCustom();
  }

  Future<void> _editTarget() async {
    final c = TextEditingController(text: '$_target');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cs.surface,
        title: Text(tr('Target count')),
        content: TextField(
            controller: c, autofocus: true, keyboardType: TextInputType.number),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('Save'))),
        ],
      ),
    );
    final t = int.tryParse(c.text.trim()) ?? 0;
    if (ok != true || t < 1) return;
    setState(() {
      _over[_d.en] = t.clamp(1, 100000);
      if (_count >= _target) _count = 0;
    });
    if (_d.custom) {
      _custom = [
        for (final x in _custom)
          x == _d ? _Dhikr(x.en, x.ar, _over[_d.en]!, custom: true) : x
      ];
      await _saveCustom();
    }
  }

  @override
  void dispose() {
    _saver?.cancel();
    _flush();
    super.dispose();
  }

  Future<void> _flush() async {
    if (_pending <= 0 || FirebaseAuth.instance.currentUser == null) return;
    final n = _pending;
    final name = _d.en;
    _pending = 0;
    try {
      await Db.col('tasbeeh').doc(Db.today()).set({
        'count': FieldValue.increment(n),
        'byDhikr': {name: FieldValue.increment(n)},
        'date': Db.today(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      _pending += n;
    }
  }

  void _tap() {
    setState(() {
      _count++;
      _pending++;
    });
    _saver?.cancel();
    _saver = Timer(const Duration(seconds: 3), _flush);
    if (_count >= _target) {
      HapticFeedback.heavyImpact();
      setState(() {
        _count = 0;
        _rounds++;
      });
      _flush();
      context.toast('${_d.en}: ${tr('round complete')}');
    } else {
      HapticFeedback.lightImpact();
    }
  }

  void _reset() {
    setState(() {
      _count = 0;
      _rounds = 0;
    });
    _flush();
  }

  @override
  Widget build(BuildContext context) {
    final p = _count / _target;
    return AppBg(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            FadeSlide(
                child: Text(tr('Tasbeeh'),
                    style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 30,
                        color: context.bright))),
            const SizedBox(height: 14),
            FadeSlide(
              index: 1,
              child: SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _list.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    if (i == _list.length) {
                      return ActionChip(
                        avatar: Icon(Icons.add,
                            size: 18, color: context.cs.primary),
                        label: Text(tr('Custom')),
                        onPressed: _addCustom,
                      );
                    }
                    return GestureDetector(
                      onLongPress:
                          _list[i].custom ? () => _deleteCustom(i) : null,
                      child: ChoiceChip(
                        label: Text(_list[i].en),
                        selected: _idx == i,
                        onSelected: (_) {
                          _flush();
                          setState(() {
                            _idx = i;
                            _count = 0;
                            _rounds = 0;
                          });
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 22),
            FadeSlide(
              index: 2,
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: 300),
                child: _d.ar.isEmpty
                    ? Text(_d.en,
                        key: ValueKey('en$_idx'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 26,
                            height: 1.8,
                            color: context.cs.primary))
                    : Text(_d.ar,
                        key: ValueKey(_idx),
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontSize: 34,
                            height: 1.8,
                            color: context.cs.primary)),
              ),
            ),
            const SizedBox(height: 14),
            FadeSlide(
              index: 3,
              child: Center(
                child: GestureDetector(
                  onTapDown: (_) => setState(() => _down = true),
                  onTapUp: (_) => setState(() => _down = false),
                  onTapCancel: () => setState(() => _down = false),
                  onTap: _tap,
                  child: PulsePop(
                      trigger: _count + _rounds * 100000,
                      color: context.cs.primary,
                      ringSize: 270,
                      child: AnimatedScale(
                        scale: _down ? .93 : 1,
                        duration: Duration(milliseconds: 110),
                        child: SizedBox(
                          width: 250,
                          height: 250,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: p),
                            duration: Duration(milliseconds: 250),
                            builder: (_, v, __) => CustomPaint(
                              painter: _Ring(
                                  v, context.cs.primary, context.cs.outline),
                              child: Center(
                                child: Container(
                                  width: 200,
                                  height: 200,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: context.cs.surface,
                                    boxShadow: [
                                      BoxShadow(
                                          color: context.cs.primary
                                              .withOpacity(_down ? .45 : .2),
                                          blurRadius: _down ? 36 : 22)
                                    ],
                                  ),
                                  child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        AnimatedSwitcher(
                                          duration: Duration(milliseconds: 120),
                                          transitionBuilder: (c, a) =>
                                              ScaleTransition(
                                                  scale: a, child: c),
                                          child: Text('$_count',
                                              key: ValueKey(_count),
                                              style: TextStyle(
                                                  fontSize: 64,
                                                  fontWeight: FontWeight.w800)),
                                        ),
                                        Text('${tr('of')} ${_target}',
                                            style: TextStyle(
                                                color: context.muted)),
                                      ]),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )),
                ),
              ),
            ),
            const SizedBox(height: 14),
            FadeSlide(
                index: 4,
                child: _Beads(
                    count: _count + _rounds * _target,
                    color: context.cs.primary)),
            const SizedBox(height: 18),
            FadeSlide(
              index: 4,
              child: Row(children: [
                Expanded(
                    child:
                        _stat(context, tr('Rounds'), '$_rounds', Icons.loop)),
                const SizedBox(width: 12),
                Expanded(
                  child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: Db.isGuest
                        ? const Stream<
                            DocumentSnapshot<Map<String, dynamic>>>.empty()
                        : Db.col('tasbeeh').doc(Db.today()).snapshots(),
                    builder: (_, s) => _stat(
                        context,
                        tr('Today (saved)'),
                        '${(s.data?.data()?['count'] ?? 0)}',
                        Icons.cloud_done_outlined),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
              TextButton.icon(
                  onPressed: _reset,
                  icon: Icon(Icons.restart_alt),
                  label: Text(tr('Reset'))),
              TextButton.icon(
                  onPressed: _editTarget,
                  icon: Icon(Icons.edit_outlined),
                  label: Text(tr('Change target'))),
            ]),
            Center(
                child: Text(
                    tr('Tip: press and hold your own tasbeeh to delete it.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted, fontSize: 11.5))),
          ],
        ),
      ),
    );
  }

  Widget _stat(BuildContext c, String l, String v, IconData i) => SCard(
        child: Row(children: [
          Icon(i, color: c.cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(v,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text(l, style: TextStyle(color: c.muted, fontSize: 12)),
            ]),
          ),
        ]),
      );
}

class _Ring extends CustomPainter {
  final double p;
  final Color fg, bg;
  _Ring(this.p, this.fg, this.bg);
  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(8, 8, s.width - 16, s.height - 16);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = bg;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = fg;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * p, false, arc);
  }

  @override
  bool shouldRepaint(covariant _Ring o) => o.p != p || o.fg != fg || o.bg != bg;
}

/// 3D jaisi tasbeeh ke daane: har tap par mala aage khisakti hai
class _Beads extends StatelessWidget {
  final int count;
  final Color color;
  const _Beads({required this.count, required this.color});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: count.toDouble()),
        duration: Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => LayoutBuilder(builder: (_, cs) {
          final sp = cs.maxWidth / 8;
          final frac = v - v.floorToDouble();
          final kids = <Widget>[
            Positioned(
                left: 0,
                right: 0,
                top: 31,
                child: Container(height: 2, color: color.withOpacity(.4))),
          ];
          for (int i = -5; i <= 5; i++) {
            final d = i - frac;
            final x = cs.maxWidth / 2 + d * sp;
            final k = (1 - d.abs() * .11).clamp(.35, 1.0);
            final r = 22 * k;
            kids.add(Positioned(
              left: x - r,
              top: 32 - r,
              width: r * 2,
              height: r * 2,
              child: Opacity(
                opacity: (1 - d.abs() / 5.5).clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: Alignment(-.35, -.4),
                      radius: .95,
                      colors: [
                        Color.lerp(color, Colors.white, .65)!,
                        color,
                        Color.lerp(color, Colors.black, .55)!
                      ],
                      stops: [0, .45, 1],
                    ),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(.35),
                          blurRadius: 6,
                          offset: Offset(0, 3))
                    ],
                  ),
                ),
              ),
            ));
          }
          return Stack(clipBehavior: Clip.hardEdge, children: kids);
        }),
      ),
    );
  }
}
