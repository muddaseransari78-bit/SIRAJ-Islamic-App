import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/prayer_service.dart';
import '../core/ui.dart';
import '../widgets/floating_nav.dart';

class _Spot {
  final double lat, lng;
  final String city, country;
  const _Spot(this.lat, this.lng, this.city, this.country);
}

/// Where the phone is. Works without internet too (saved GPS point, last known position, or Lahore as a start).
Future<_Spot> _findSpot() async {
  try {
    final d = await PrayerService.load();
    return _Spot(d.lat, d.lng, d.city, d.country);
  } catch (_) {}
  try {
    final s = await Db.ensureUser();
    if (s['lat'] is num && s['lng'] is num)
      return _Spot((s['lat'] as num).toDouble(), (s['lng'] as num).toDouble(),
          'My location', '');
  } catch (_) {}
  try {
    final p = await Geolocator.getLastKnownPosition();
    if (p != null) return _Spot(p.latitude, p.longitude, 'My location', '');
  } catch (_) {}
  return const _Spot(31.5204, 74.3587, 'Lahore', 'Pakistan');
}

class QiblaScreen extends StatefulWidget {
  final bool embedded;
  const QiblaScreen({super.key, this.embedded = false});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  late Future<_Spot> _f = _findSpot();
  StreamSubscription<CompassEvent>? _sub;
  StreamSubscription<AccelerometerEvent>? _accSub;
  StreamSubscription<MagnetometerEvent>? _magSub;
  Timer? _watch;
  List<double>? _g, _m; // smoothed gravity / magnetic field (fallback sensors)
  double? _heading, _last;
  double _acc = 0;
  bool _aligned = false, _locating = false;

  static double bearing(double lat, double lng) {
    const kLat = 21.4225, kLng = 39.8262;
    final p1 = lat * math.pi / 180, p2 = kLat * math.pi / 180;
    final dl = (kLng - lng) * math.pi / 180;
    final y = math.sin(dl) * math.cos(p2);
    final x = math.cos(p1) * math.sin(p2) -
        math.sin(p1) * math.cos(p2) * math.cos(dl);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  /// Great-circle distance to the Kaaba in km.
  static double distanceKm(double lat, double lng) {
    const kLat = 21.4225, kLng = 39.8262;
    final p1 = lat * math.pi / 180, p2 = kLat * math.pi / 180;
    final dp = p2 - p1, dl = (kLng - lng) * math.pi / 180;
    final a = math.sin(dp / 2) * math.sin(dp / 2) +
        math.cos(p1) * math.cos(p2) * math.sin(dl / 2) * math.sin(dl / 2);
    return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  void _onHeading(double h) {
    final hh = (h + 360) % 360;
    if (_last == null) {
      _acc = hh;
    } else {
      _acc += ((hh - _last! + 540) % 360) - 180;
    }
    _last = hh;
    if (mounted) setState(() => _heading = hh);
  }

  @override
  void initState() {
    super.initState();
    final ev = FlutterCompass.events;
    if (ev != null) {
      _sub = ev.listen((e) {
        final h = e.heading;
        if (h != null) _onHeading(h);
      }, onError: (_) => _startFallback());
    }
    // If the ready-made compass gives nothing in 2 seconds, read the raw sensors ourselves.
    _watch = Timer(const Duration(seconds: 2), () {
      if (_heading == null) _startFallback();
    });
  }

  /// Own compass from the accelerometer + magnetometer (tilt compensated).
  void _startFallback() {
    if (_accSub != null || !mounted) return;
    List<double> lp(List<double>? old, double x, double y, double z) =>
        old == null
            ? [x, y, z]
            : [
                old[0] + .2 * (x - old[0]),
                old[1] + .2 * (y - old[1]),
                old[2] + .2 * (z - old[2])
              ];
    try {
      _accSub = accelerometerEventStream()
          .listen((e) => _g = lp(_g, e.x, e.y, e.z), onError: (_) {});
      _magSub = magnetometerEventStream().listen((e) {
        _m = lp(_m, e.x, e.y, e.z);
        final g = _g, m = _m;
        if (g == null || m == null) return;
        final double ax = g[0];
        final double ay = g[1];
        final double az = g[2];

        final double mx = m[0];
        final double my = m[1];
        final double mz = m[2];

        double hx = my * az - mz * ay;
        double hy = mz * ax - mx * az;
        double hz = mx * ay - my * ax;

        final double nh = math.sqrt(hx * hx + hy * hy + hz * hz);
        if (nh < 0.1) return;

        hx /= nh;
        hy /= nh;
        hz /= nh;

        final double na = math.sqrt(ax * ax + ay * ay + az * az);
        if (na == 0) return;

        final double bx = ax / na;
        final double by = ay / na;
        final double bz = az / na;

        final double northY = bz * hx - bx * hz;
        final double deg = math.atan2(hy, northY) * 180 / math.pi;

        _onHeading(deg);
        _onHeading(deg);
      }, onError: (_) {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _watch?.cancel();
    _sub?.cancel();
    _accSub?.cancel();
    _magSub?.cancel();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final err = await PrayerService.detectLocation();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (err == null) _f = _findSpot();
    });
    if (err != null) context.toast(tr(err));
  }

  String _dir(double d) {
    const n = [
      'N',
      'NNE',
      'NE',
      'ENE',
      'E',
      'ESE',
      'SE',
      'SSE',
      'S',
      'SSW',
      'SW',
      'WSW',
      'W',
      'WNW',
      'NW',
      'NNW'
    ];
    return tr('dir.${n[((d / 22.5) + .5).floor() % 16]}');
  }

  Widget _body(BuildContext context) {
    final t = context.th;
    return FutureBuilder<_Spot>(
      future: _f,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Glass(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${snap.error}'.replaceFirst('Exception: ', ''),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  GradientButton(
                      label: tr('Use my location'),
                      icon: Icons.my_location_rounded,
                      compact: true,
                      busy: _locating,
                      onTap: _locate),
                ]),
              ),
            ),
          );
        }
        final d = snap.data!;
        final q = bearing(d.lat, d.lng);
        final h = _heading;
        final diff = h == null ? 999.0 : (((q - h + 540) % 360) - 180).abs();
        final aligned = diff < 4;
        if (aligned != _aligned) {
          _aligned = aligned;
          if (aligned) HapticFeedback.mediumImpact();
        }
        final col = aligned ? const Color(0xFF34D399) : t.accent;
        final turn = h == null ? 0.0 : (((q - h + 540) % 360) - 180);
        return ListView(
          padding:
              EdgeInsets.fromLTRB(18, 12, 18, FloatingNav.reserve(context)),
          children: [
            FadeSlide(
              child: Column(children: [
                Text(tr('Qibla Direction'),
                    style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 30,
                        color: t.accentBright)),
                const SizedBox(height: 6),
                Text(tr('Direction of the Kaaba (Makkah) from your location.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted)),
              ]),
            ),
            const SizedBox(height: 16),
            FadeSlide(
              index: 1,
              child: Glass(
                radius: 32,
                blur: 0,
                padding: const EdgeInsets.fromLTRB(16, 26, 16, 22),
                child: Column(children: [
                  PulsePop(
                    trigger: aligned ? 1 : 0,
                    color: col,
                    ringSize: 300,
                    child: SizedBox(
                      width: 300,
                      height: 300,
                      child: Stack(alignment: Alignment.center, children: [
                        AnimatedContainer(
                          duration: Mo.medium,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: col.withOpacity(aligned ? .65 : .18),
                                  blurRadius: aligned ? 46 : 26,
                                  spreadRadius: aligned ? 6 : 0)
                            ],
                          ),
                        ),
                        AnimatedRotation(
                          turns: -_acc / 360,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOut,
                          child: CustomPaint(
                            size: const Size(300, 300),
                            painter: _Dial(
                                q: q,
                                accent: col,
                                bright: t.accentBright,
                                face: t.surface,
                                text: t.text,
                                muted: t.muted),
                          ),
                        ),
                        // fixed marker: where the phone points
                        Align(
                            alignment: Alignment.topCenter,
                            child: Icon(Icons.arrow_drop_down_rounded,
                                size: 40, color: t.accentBright)),
                        Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: col,
                                border: Border.all(
                                    color: Colors.black54, width: 3))),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${q.round()}\u00B0',
                            style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 52,
                                color: t.accentBright)),
                        const SizedBox(width: 8),
                        Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(_dir(q),
                                style: TextStyle(
                                    fontSize: 20, color: context.muted))),
                      ]),
                  Text(
                      '${tr('from true North')}  |  ${distanceKm(d.lat, d.lng).round()} ${tr('km to the Kaaba')}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.muted)),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.place_outlined, size: 16, color: context.muted),
                    const SizedBox(width: 4),
                    Flexible(
                        child: Text(
                            d.country.isEmpty
                                ? d.city
                                : '${d.city}, ${d.country}',
                            style: TextStyle(color: context.muted))),
                  ]),
                  const SizedBox(height: 14),
                  AnimatedSwitcher(
                    duration: Mo.quick,
                    child: Container(
                      key: ValueKey(h == null
                          ? 0
                          : aligned
                              ? 1
                              : 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          color: col.withOpacity(.16),
                          border: Border.all(color: col.withOpacity(.5))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(
                            h == null
                                ? Icons.sensors_off_rounded
                                : aligned
                                    ? Icons.check_circle_rounded
                                    : (turn > 0
                                        ? Icons.rotate_right_rounded
                                        : Icons.rotate_left_rounded),
                            color: col,
                            size: 20),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            h == null
                                ? tr(
                                    'No compass sensor found. Hold the phone flat and move it in a figure 8.')
                                : aligned
                                    ? tr('You are facing the Qibla.')
                                    : '${tr(turn > 0 ? 'Turn right' : 'Turn left')} ${turn.abs().round()}\u00B0',
                            style: TextStyle(
                                color: col, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                      label: tr('Use my location'),
                      icon: Icons.my_location_rounded,
                      compact: true,
                      busy: _locating,
                      onTap: _locate),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _body(context);
    return Scaffold(
        appBar: AppBar(title: Text(tr('Qibla'))),
        body: AppBg(child: SafeArea(child: _body(context))));
  }
}

class _Dial extends CustomPainter {
  final double q;
  final Color accent, bright, face, text, muted;
  _Dial(
      {required this.q,
      required this.accent,
      required this.bright,
      required this.face,
      required this.text,
      required this.muted});

  void _label(Canvas c, String s, Offset o, Color col, double size) {
    final tp = TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                color: col, fontSize: size, fontWeight: FontWeight.w800)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2 - 4;
    canvas.drawCircle(c, r, Paint()..color = face.withOpacity(.88));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..shader =
              SweepGradient(colors: [accent, bright, accent, bright, accent])
                  .createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(
        c,
        r - 40,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = muted.withOpacity(.35));
    for (int i = 0; i < 72; i++) {
      final a = i * math.pi / 36 - math.pi / 2;
      final long = i % 6 == 0;
      final len = long ? 14.0 : 7.0;
      canvas.drawLine(
          c + Offset(math.cos(a), math.sin(a)) * (r - 10 - len),
          c + Offset(math.cos(a), math.sin(a)) * (r - 10),
          Paint()
            ..strokeWidth = long ? 2 : 1
            ..color = muted.withOpacity(long ? .8 : .45));
    }
    const dirs = ['N', 'E', 'S', 'W'];
    for (int i = 0; i < 4; i++) {
      final a = i * math.pi / 2 - math.pi / 2;
      _label(canvas, dirs[i], c + Offset(math.cos(a), math.sin(a)) * (r - 46),
          i == 0 ? const Color(0xFFF87171) : text, 17);
    }
    // line and Kaaba marker at the qibla bearing
    final qa = q * math.pi / 180 - math.pi / 2;
    final dir = Offset(math.cos(qa), math.sin(qa));
    canvas.drawLine(
        c,
        c + dir * (r - 62),
        Paint()
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(colors: [accent.withOpacity(.2), bright])
              .createShader(Rect.fromPoints(c, c + dir * (r - 62))));
    final k = c + dir * (r - 40);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: k, width: 34, height: 34),
            const Radius.circular(8)),
        Paint()..color = bright.withOpacity(.25));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: k, width: 24, height: 24),
            const Radius.circular(4)),
        Paint()..color = const Color(0xFF111111));
    canvas.drawRect(
        Rect.fromCenter(center: k - const Offset(0, 4), width: 24, height: 4),
        Paint()..color = bright);
  }

  @override
  bool shouldRepaint(covariant _Dial o) => o.q != q || o.accent != accent;
}
