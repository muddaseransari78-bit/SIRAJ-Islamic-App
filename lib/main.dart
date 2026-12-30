import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/material.dart' hide Icon, Icons;
import 'core/boot.dart';
import 'core/i18n.dart';
import 'core/theme.dart';
import 'core/logger.dart';
import 'core/prefs.dart';
import 'screens/splash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (d) {
    FlutterError.presentError(d);
    AppLog.error(d.exception, d.stack);
  };
  PlatformDispatcher.instance.onError = (e, st) {
    AppLog.error(e, st);
    return true;
  };
  await Prefs.init();
  // Firebase / Quran / translations load in the background while the splash plays.
  Boot.run();
  runApp(const SirajApp());
}

class SirajApp extends StatelessWidget {
  const SirajApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: themeId,
      builder: (_, id, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SIRAJ',
        theme: buildTheme(themeById(id)),
        builder: (c, child) {
          // A very large system font is the main cause of "BOTTOM OVERFLOWED BY n PIXELS":
          // the text scale is kept in a safe range so cards never overflow.
          final mq = MediaQuery.of(c);
          return MediaQuery(
            data: mq.copyWith(
                textScaler: mq.textScaler
                    .clamp(minScaleFactor: .85, maxScaleFactor: 1.08)),
            child: ValueListenableBuilder<String>(
              valueListenable: langId,
              builder: (_, l, __) => Directionality(
                textDirection:
                    l == 'en' ? TextDirection.ltr : TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
        },
        home: const SplashScreen(),
      ),
    );
  }
}
