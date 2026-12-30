import 'dart:ui' show ImageFilter;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/actions.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../screens/search_screen.dart';

/// Top bar: logo + name, theme button, language, search, menu (3 lines),
/// and a thin accent line that fills as the page is scrolled.
class SirajTopBar extends StatelessWidget {
  final ValueListenable<double> progress;
  final VoidCallback onMenu;
  final VoidCallback? onHome;
  const SirajTopBar(
      {super.key, required this.progress, required this.onMenu, this.onHome});

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(
            color: t.surface.withOpacity(t.dark ? .58 : .78),
            border: Border(bottom: BorderSide(color: t.border.withOpacity(.4))),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: 58,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 14, end: 6),
                child: Row(children: [
                  // tap the logo or the name: go to Home
                  Semantics(
                    button: true,
                    label: tr('Home'),
                    child: SquashStretch(
                      amount: .06,
                      onTap: onHome,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 8, horizontal: 2),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const AppLogo(size: 38),
                          const SizedBox(width: 10),
                          Text(tr('SIRAJ'),
                              style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 22,
                                  letterSpacing: .5,
                                  fontWeight: FontWeight.w600,
                                  color: t.accentBright)),
                        ]),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const ThemeButton(),
                  const LangButton(),
                  IconButton(
                    tooltip: tr('Search'),
                    onPressed: () => openScreen(context, const SearchScreen()),
                    icon: const Icon(Icons.search_rounded, size: 24),
                  ),
                  IconButton(
                    tooltip: tr('Menu'),
                    onPressed: onMenu,
                    icon: const Icon(Icons.menu_rounded, size: 26),
                  ),
                ]),
              ),
            ),
            ValueListenableBuilder<double>(
              valueListenable: progress,
              builder: (_, p, __) => Align(
                alignment: AlignmentDirectional.centerStart,
                child: AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 120),
                  widthFactor: p.clamp(.02, 1.0),
                  child: Container(
                    height: 2.5,
                    decoration: BoxDecoration(
                        gradient:
                            LinearGradient(colors: [t.accentBright, t.accent])),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class ThemeButton extends StatelessWidget {
  const ThemeButton();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: themeId,
      builder: (_, id, __) {
        final t = themeById(id);
        return Semantics(
          button: true,
          label: tr('Theme'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => showThemeSheet(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.palette_outlined, size: 22),
                const SizedBox(width: 5),
                AnimatedContainer(
                  duration: Mo.medium,
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: t.accentBright,
                    boxShadow: [
                      BoxShadow(color: t.accent.withOpacity(.7), blurRadius: 8)
                    ],
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class LangButton extends StatelessWidget {
  const LangButton();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: langId,
      builder: (_, l, __) => PopupMenuButton<String>(
        tooltip: tr('Language'),
        color: context.cs.surface,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: context.cs.primary.withOpacity(.3)),
        ),
        onSelected: chooseLang,
        itemBuilder: (_) => [
          for (final e in kLangNames.entries)
            PopupMenuItem<String>(
              value: e.key,
              child: Row(children: [
                SizedBox(
                    width: 22,
                    child: e.key == l
                        ? Icon(Icons.check_rounded,
                            size: 18, color: context.bright)
                        : null),
                const SizedBox(width: 6),
                Text(e.value,
                    style: TextStyle(
                        fontWeight:
                            e.key == l ? FontWeight.w800 : FontWeight.w500)),
              ]),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: context.cs.primary.withOpacity(.14),
              border: Border.all(color: context.cs.primary.withOpacity(.4)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.language_rounded, size: 16, color: context.bright),
              const SizedBox(width: 4),
              Text(kLangs[l] ?? 'EN',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: context.bright)),
            ]),
          ),
        ),
      ),
    );
  }
}

void showThemeSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ThemeSheet(),
  );
}

class _ThemeSheet extends StatelessWidget {
  const _ThemeSheet();

  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.of(context).size.width - 40 - 24) / 3;
    return ValueListenableBuilder<String>(
      valueListenable: themeId,
      builder: (_, cur, __) {
        final t = themeById(cur);
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              decoration: BoxDecoration(
                color: t.surface.withOpacity(t.dark ? .82 : .92),
                border:
                    Border(top: BorderSide(color: t.accent.withOpacity(.4))),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                                color: t.muted.withOpacity(.5),
                                borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(children: [
                          Icon(Icons.palette_outlined, color: t.accentBright),
                          const SizedBox(width: 10),
                          Text(tr('Theme'),
                              style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 24,
                                  color: t.text)),
                        ]),
                        const SizedBox(height: 4),
                        Text(
                            tr('Every theme has its own picture and logo colour.'),
                            style: TextStyle(color: t.muted, fontSize: 13)),
                        const SizedBox(height: 16),
                        Wrap(spacing: 12, runSpacing: 14, children: [
                          for (final th in kThemes)
                            _ThemeTile(
                                theme: th, selected: th.id == cur, width: w),
                        ]),
                      ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ThemeTile extends StatelessWidget {
  final SirajTheme theme;
  final bool selected;
  final double width;
  const _ThemeTile(
      {required this.theme, required this.selected, required this.width});

  @override
  Widget build(BuildContext context) {
    final th = theme;
    return SquashStretch(
      onTap: () => chooseTheme(th.id),
      child: SizedBox(
        width: width,
        child: Column(children: [
          AnimatedContainer(
            duration: Mo.medium,
            curve: Mo.ease,
            height: 84,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: selected ? th.accentBright : th.border.withOpacity(.6),
                  width: selected ? 2.6 : 1),
              boxShadow: selected
                  ? [
                      BoxShadow(
                          color: th.accent.withOpacity(.55), blurRadius: 16)
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(fit: StackFit.expand, children: [
                ColoredBox(color: th.bg),
                Image.asset('assets/bg/${th.bgAsset}-sm.webp',
                    fit: BoxFit.cover,
                    cacheWidth: 360,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, th.bg.withOpacity(.85)],
                    ),
                  ),
                ),
                Center(
                  child: Image.asset(th.logoSmallPath,
                      width: 34,
                      height: 34,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 6,
                  child: Row(children: [
                    for (final c in [th.surface, th.surface2, th.accent])
                      Expanded(
                        child: Container(
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            decoration: BoxDecoration(
                                color: c,
                                borderRadius: BorderRadius.circular(3))),
                      ),
                  ]),
                ),
                if (selected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, color: th.accentBright),
                      child: Icon(Icons.check_rounded,
                          size: 14, color: th.onAccent),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 6),
          Text(tr('theme.${th.id}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500)),
        ]),
      ),
    );
  }
}
