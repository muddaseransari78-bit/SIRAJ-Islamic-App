import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart' hide Icon, Icons;
import 'theme.dart';
import 'neat.dart';
import 'motion.dart';

// Every screen imports ui.dart, so the motion kit (liteMode, Press, Reveal ...) comes along.
export 'motion.dart';
export 'neat.dart';

extension Ctx on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  Color get bg => th.bg;
  Color get muted => cs.onSurface.withOpacity(.62);
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  SirajTheme get th => themeById(themeId.value);
  Color get bright => th.accentBright;

  void toast(String m) {
    // inside the main shell the floating nav bar must stay visible, so lift the message above it
    final inShell = ShellScope.has(this);
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(m),
        margin: EdgeInsets.fromLTRB(16, 0, 16, inShell ? 112 : 16),
      ));
  }
}

/// Marks the area that already has the SIRAJ background, so inner pages do not paint a second one.
class BgScope extends InheritedWidget {
  const BgScope({super.key, required super.child});
  static bool has(BuildContext c) =>
      c.getElementForInheritedWidgetOfExactType<BgScope>() != null;
  @override
  bool updateShouldNotify(covariant InheritedWidget oldWidget) => false;
}

/// Present only inside the main shell (the page with the floating bottom bar).
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required super.child});
  static bool has(BuildContext c) =>
      c.getElementForInheritedWidgetOfExactType<ShellScope>() != null;
  @override
  bool updateShouldNotify(covariant InheritedWidget oldWidget) => false;
}

/// Page route that paints the theme background under the page, so every screen
/// (and its app bar) shares the same picture while the route animates.
class SirajRoute<T> extends MaterialPageRoute<T> {
  SirajRoute({required WidgetBuilder builder, super.settings})
      : super(
            builder: (c) => BgScope(child: SiteBackground(child: builder(c))));
}

/// Theme background picture + soft veil, behind everything.
class SiteBackground extends StatelessWidget {
  final Widget child;
  const SiteBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: themeId,
      builder: (_, id, __) {
        final t = themeById(id);
        return Stack(fit: StackFit.expand, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 650),
            child: _BgImage(key: ValueKey(id), t: t),
          ),
          child,
        ]);
      },
    );
  }
}

class _BgImage extends StatelessWidget {
  final SirajTheme t;
  const _BgImage({super.key, required this.t});

  @override
  Widget build(BuildContext context) {
    final veil = t.dark ? [.58, .30, .74] : [.50, .22, .62];
    return Stack(fit: StackFit.expand, children: [
      ColoredBox(color: t.bg),
      Image.asset(
        t.bgPath,
        fit: BoxFit.cover,
        cacheHeight: 1400,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              t.bg.withOpacity(veil[0]),
              t.bg.withOpacity(veil[1]),
              t.bg.withOpacity(veil[2])
            ],
          ),
        ),
      ),
    ]);
  }
}

/// Page background. Inside the main shell it does nothing (the shell already has one).
class AppBg extends StatelessWidget {
  final Widget child;
  const AppBg({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (BgScope.has(context)) return child;
    return SiteBackground(child: child);
  }
}

/// The SIRAJ logo in the colour of the active theme.
class AppLogo extends StatelessWidget {
  final double size;
  final bool small;
  const AppLogo({super.key, this.size = 40, this.small = true});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: themeId,
      builder: (_, id, __) {
        final t = themeById(id);
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          child: Image.asset(
            small ? t.logoSmallPath : t.logoPath,
            key: ValueKey('$id$small'),
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => SizedBox(width: size, height: size),
          ),
        );
      },
    );
  }
}

/// Glass-look card. Blur is off by default: a BackdropFilter inside a scrolling list (with the Reveal fade)
/// makes cards overlap and cut each other while scrolling. Only use blur on screens that do not scroll.
class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final double blur;
  final VoidCallback? onTap;
  final Color? tint;
  const Glass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin = EdgeInsets.zero,
    this.radius = 24,
    this.blur = 0,
    this.onTap,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final cs = context.cs;
    final r = BorderRadius.circular(radius);
    final body = Container(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (tint ?? cs.surface).withOpacity(dark ? .74 : .86),
            cs.surface.withOpacity(dark ? .62 : .78),
          ],
        ),
        border: Border.all(color: cs.primary.withOpacity(dark ? .22 : .30)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(dark ? .28 : .08),
              blurRadius: 22,
              offset: const Offset(0, 10))
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: blur <= 0
            ? body
            : BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: body),
      ),
    );
  }
}

/// Standard card used by most screens (glass look, no blur so lists stay fast).
class SCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;
  const SCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Glass(
        padding: padding, margin: margin, radius: 20, blur: 0, child: child);
    // tappable cards squash when pressed and spring back (squash and stretch)
    return onTap == null
        ? card
        : SquashStretch(amount: .05, onTap: onTap, child: card);
  }
}

/// Serif title with the short accent line under it (like the web app).
class SectionTitle extends StatelessWidget {
  final String text;
  final String? sub;
  final bool center;
  const SectionTitle(this.text, {super.key, this.sub, this.center = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(text,
            textAlign: center ? TextAlign.center : TextAlign.start,
            style: TextStyle(
                fontFamily: 'serif',
                fontSize: 26,
                height: 1.15,
                fontWeight: FontWeight.w500,
                color: context.cs.onSurface)),
        const SizedBox(height: 8),
        Container(
          width: 64,
          height: 3,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            gradient: LinearGradient(colors: [
              context.cs.primary,
              context.cs.primary.withOpacity(0)
            ]),
          ),
        ),
        if (sub != null) ...[
          const SizedBox(height: 10),
          Text(sub!,
              textAlign: center ? TextAlign.center : TextAlign.start,
              style: TextStyle(color: context.muted, height: 1.45)),
        ],
      ],
    );
  }
}

/// Icon inside the small rounded tile used on cards.
class IconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  const IconTile(this.icon, {super.key, this.size = 48, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.cs.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .32),
        color: c.withOpacity(.16),
        border: Border.all(color: c.withOpacity(.35)),
      ),
      child: Icon(icon, color: context.bright, size: size * .5),
    );
  }
}

/// Big gradient button (Log in, Open Quran ...). Squashes on press.
class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool busy;
  final bool compact;
  const GradientButton(
      {super.key,
      required this.label,
      this.icon,
      this.onTap,
      this.busy = false,
      this.compact = false});

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    final child = Container(
      height: compact ? 46 : 56,
      padding: EdgeInsets.symmetric(horizontal: compact ? 22 : 28),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        gradient: LinearGradient(colors: [t.accentBright, t.accent]),
        boxShadow: [
          BoxShadow(
              color: t.accent.withOpacity(.45),
              blurRadius: 22,
              offset: const Offset(0, 8))
        ],
      ),
      child: busy
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: t.onAccent))
          : Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: t.onAccent),
                const SizedBox(width: 8)
              ],
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: compact ? 14 : 16,
                        fontWeight: FontWeight.w700,
                        color: t.onAccent)),
              ),
            ]),
    );
    return WindUp(onTap: busy ? null : onTap, child: child);
  }
}

/// Small rounded label.
class Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  const Pill(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: context.cs.primary.withOpacity(.14),
        border: Border.all(color: context.cs.primary.withOpacity(.4)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: context.bright),
          const SizedBox(width: 6)
        ],
        Text(text,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.bright)),
      ]),
    );
  }
}

/// Fade + slide-up entrance animation (index staggers the items).
class FadeSlide extends StatelessWidget {
  final Widget child;
  final int index;
  const FadeSlide({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    if (liteMode.value) return child;
    final i = index > 10 ? 10 : index;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + i * 70),
      curve: Curves.easeOutCubic,
      builder: (_, v, ch) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 26 * (1 - v)), child: ch),
      ),
      child: child,
    );
  }
}

/// Tap target with squash & stretch.
class Press extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Press({super.key, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) =>
      SquashStretch(onTap: onTap, child: child);
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Center(
        child: FadeSlide(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              IconTile(icon, size: 72),
              const SizedBox(height: 14),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted)),
            ]),
          ),
        ),
      );
}

/// 3D tilt effect: drag a card with a finger to tilt it (does not block scrolling).
class TiltCard extends StatefulWidget {
  final Widget child;
  const TiltCard({super.key, required this.child});
  @override
  State<TiltCard> createState() => _TiltCardState();
}

class _TiltCardState extends State<TiltCard> {
  double rx = 0, ry = 0;
  void _reset() => setState(() {
        rx = 0;
        ry = 0;
      });

  @override
  Widget build(BuildContext context) {
    if (liteMode.value) return widget.child;
    return Listener(
      onPointerMove: (e) => setState(() {
        ry = (ry + e.delta.dx * .012).clamp(-.35, .35);
        rx = (rx - e.delta.dy * .012).clamp(-.35, .35);
      }),
      onPointerUp: (_) => _reset(),
      onPointerCancel: (_) => _reset(),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween<Offset>(begin: Offset.zero, end: Offset(rx, ry)),
        duration: const Duration(milliseconds: 140),
        builder: (_, o, ch) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .001)
            ..rotateX(o.dx)
            ..rotateY(o.dy),
          child: ch,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Header at the top of inner pages: icon tile with a soft glow, serif title and a short line of help.
class PageHero extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? sub;
  const PageHero(
      {super.key, required this.icon, required this.title, this.sub});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Reveal(
        from: RevealFrom.zoom,
        child: Glass(
          radius: 26,
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Aura(
                color: context.cs.primary,
                blur: 22,
                child: IconTile(icon, size: 58)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 23,
                            height: 1.15,
                            color: context.bright)),
                    if (sub != null) ...[
                      const SizedBox(height: 4),
                      Text(sub!,
                          style: TextStyle(
                              color: context.muted,
                              fontSize: 12.5,
                              height: 1.4)),
                    ],
                  ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Grid cells are taller when the phone uses a big font, so text never overflows
/// ("BOTTOM OVERFLOWED BY n PIXELS"). Use it for every childAspectRatio.
double fitRatio(BuildContext c, double ratio) {
  final s = MediaQuery.textScalerOf(c).scale(16) / 16;
  return ratio / s.clamp(1.0, 1.5);
}
