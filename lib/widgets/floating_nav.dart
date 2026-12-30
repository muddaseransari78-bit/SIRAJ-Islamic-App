import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/ui.dart';

class NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const NavItem(this.icon, this.activeIcon, this.label);
}

/// Floating bottom bar with a raised bubble that hops (in an arc) to the chosen
/// tab and a scoop cut into the bar under it. Squash & stretch on landing,
/// the label fades in afterwards (secondary action).
class FloatingNav extends StatefulWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<NavItem> items;
  const FloatingNav(
      {super.key,
      required this.index,
      required this.onTap,
      required this.items});

  static const double barHeight = 76;
  static const double _bubbleR = 27;
  static const double _cy = 14;
  static const double _notchR = 34;
  static const double _inset = 66;

  /// Space a page must keep free at its bottom so nothing hides behind the bar.
  static double reserve(BuildContext c) =>
      barHeight + 30 + MediaQuery.of(c).padding.bottom;

  @override
  State<FloatingNav> createState() => _FloatingNavState();
}

class _FloatingNavState extends State<FloatingNav>
    with TickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 560));
  late final AnimationController _land = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 650));
  late double _from = widget.index.toDouble();
  late double _to = widget.index.toDouble();
  late int _oldIdx = widget.index;

  @override
  void initState() {
    super.initState();
    _move.value = 1;
    _land.value = 1;
    _move.addStatusListener((s) {
      if (s == AnimationStatus.completed && _from != _to) {
        _from = _to;
        _land.forward(from: 0);
      }
    });
  }

  double get _pos => _from + (_to - _from) * Mo.ease.transform(_move.value);

  @override
  void didUpdateWidget(covariant FloatingNav old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _oldIdx = old.index;
      _from = _pos;
      _to = widget.index.toDouble();
      if (liteMode.value) {
        _from = _to;
        _move.value = 1;
        _land.value = 1;
      } else {
        _move.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _move.dispose();
    _land.dispose();
    super.dispose();
  }

  Path _path(double w, double h, double cx) {
    const r = 24.0,
        cy = FloatingNav._cy,
        rr = FloatingNav._notchR,
        f = 10.0,
        da = 0.16;
    final dx = math.sqrt(rr * rr - cy * cy);
    final a0 = math.atan2(-cy, -dx);
    final a1 = math.atan2(-cy, dx) - 2 * math.pi;
    final startA = a0 - da;
    final sweep = (a1 + da) - startA;
    final s = Offset(cx + rr * math.cos(startA), cy + rr * math.sin(startA));
    final p = Path()
      ..moveTo(r, 0)
      ..lineTo(cx - dx - f, 0)
      ..quadraticBezierTo(cx - dx, 0, s.dx, s.dy)
      ..arcTo(Rect.fromCircle(center: Offset(cx, cy), radius: rr), startA,
          sweep, false)
      ..quadraticBezierTo(cx + dx, 0, cx + dx + f, 0)
      ..lineTo(w - r, 0)
      ..arcTo(Rect.fromLTWH(w - 2 * r, 0, 2 * r, 2 * r), -math.pi / 2,
          math.pi / 2, false)
      ..lineTo(w, h - r)
      ..arcTo(Rect.fromLTWH(w - 2 * r, h - 2 * r, 2 * r, 2 * r), 0, math.pi / 2,
          false)
      ..lineTo(r, h)
      ..arcTo(Rect.fromLTWH(0, h - 2 * r, 2 * r, 2 * r), math.pi / 2,
          math.pi / 2, false)
      ..lineTo(0, r)
      ..arcTo(Rect.fromLTWH(0, 0, 2 * r, 2 * r), math.pi, math.pi / 2, false)
      ..close();
    return p;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final n = widget.items.length;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          14, 0, 14, 12 + MediaQuery.of(context).padding.bottom),
      child: SizedBox(
        height: FloatingNav.barHeight,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          final h = FloatingNav.barHeight;
          final inset = n > 5 ? 46.0 : FloatingNav._inset;
          final sp = (w - 2 * inset) / (n - 1);
          double xOf(double pos) {
            final x = inset + pos * sp;
            return rtl ? w - x : x;
          }

          return AnimatedBuilder(
            animation: Listenable.merge([_move, _land]),
            builder: (context, _) {
              final pos = _pos;
              final cx = xOf(pos);
              final m = _move.value;
              final hop = math.sin(math.pi * m) * 16;
              final landT = Curves.elasticOut.transform(_land.value);
              final squash = (1 - landT) * .22;
              final stretch = math.sin(math.pi * m) * .10;
              final scaleX = 1 + squash - stretch * .5;
              final scaleY = 1 - squash + stretch;
              final icon =
                  (_move.isAnimating && m < .5) ? _oldIdx : widget.index;
              final ring = _land.value;
              return Stack(clipBehavior: Clip.none, children: [
                // frosted bar with the scoop under the bubble
                Positioned.fill(
                  child: ClipPath(
                    clipper: _PathClipper(_path(w, h, cx)),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              t.surface.withOpacity(t.dark ? .78 : .86),
                              t.surface.withOpacity(t.dark ? .90 : .94)
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                        painter: _OutlinePainter(
                            _path(w, h, cx), t.accent.withOpacity(.38))),
                  ),
                ),
                // tabs: icon for every tab except the active one, which shows its label
                for (int i = 0; i < n; i++)
                  Positioned(
                    left: xOf(i.toDouble()) - sp / 2,
                    width: sp,
                    top: 0,
                    bottom: 0,
                    child: Semantics(
                      button: true,
                      selected: i == widget.index,
                      label: widget.items[i].label,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => widget.onTap(i),
                        child: Stack(alignment: Alignment.center, children: [
                          Positioned(
                            top: 26,
                            child: AnimatedOpacity(
                              opacity: i == widget.index ? 0 : 1,
                              duration: Mo.quick,
                              child: Icon(widget.items[i].icon,
                                  size: 24, color: t.muted),
                            ),
                          ),
                          Positioned(
                            bottom: 8,
                            child: AnimatedSlide(
                              offset: Offset(0, i == widget.index ? 0 : .6),
                              duration: Mo.medium,
                              curve: Mo.overshoot,
                              child: AnimatedOpacity(
                                opacity: i == widget.index ? 1 : 0,
                                duration: Mo.medium,
                                child: Text(widget.items[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.fade,
                                    softWrap: false,
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: t.accentBright)),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                // landing ring (secondary action)
                if (_land.isAnimating)
                  Positioned(
                    left: cx - 44,
                    top: FloatingNav._cy - 44,
                    child: IgnorePointer(
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: t.accent.withOpacity((1 - ring) * .6),
                              width: 2.5 * (1 - ring) + .3),
                        ),
                        transformAlignment: Alignment.center,
                        transform: Matrix4.diagonal3Values(
                            .6 + .5 * ring, .6 + .5 * ring, 1),
                      ),
                    ),
                  ),
                // the bubble: hops along an arc, squashes on landing
                Positioned(
                  left: cx - FloatingNav._bubbleR,
                  top: FloatingNav._cy - FloatingNav._bubbleR - hop,
                  child: IgnorePointer(
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
                      child: Container(
                        width: FloatingNav._bubbleR * 2,
                        height: FloatingNav._bubbleR * 2,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [t.accentBright, t.accent],
                          ),
                          boxShadow: [
                            BoxShadow(
                                color: t.accent.withOpacity(.55),
                                blurRadius: 18,
                                offset: const Offset(0, 6))
                          ],
                        ),
                        child: Icon(
                            widget.items[icon.clamp(0, n - 1)].activeIcon,
                            size: 26,
                            color: t.onAccent),
                      ),
                    ),
                  ),
                ),
              ]);
            },
          );
        }),
      ),
    );
  }
}

class _PathClipper extends CustomClipper<Path> {
  final Path path;
  _PathClipper(this.path);
  @override
  Path getClip(Size size) => path;
  @override
  bool shouldReclip(covariant _PathClipper old) => true;
}

class _OutlinePainter extends CustomPainter {
  final Path path;
  final Color color;
  _OutlinePainter(this.path, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _OutlinePainter old) => true;
}
