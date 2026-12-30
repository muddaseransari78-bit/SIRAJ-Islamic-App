import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/actions.dart';
import '../core/i18n.dart';
import '../core/quran.dart';
import '../core/quran_audio.dart';
import '../core/ui.dart';
import '../screens/surah_reader.dart';

/// Small player at the bottom of the main screen. It appears while a recitation is playing
/// (also after you leave the Surah page) and lets you pause, stop or go back to the surah.
class MiniAudioBar extends StatelessWidget {
  const MiniAudioBar({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: QuranAudio.tick,
      builder: (context, _, __) {
        final on = QuranAudio.active;
        final s = QuranAudio.surah, a = QuranAudio.ayah;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (c, anim) => SizeTransition(
              sizeFactor: anim,
              axisAlignment: -1,
              child: FadeTransition(opacity: anim, child: c)),
          child: !on
              ? const SizedBox.shrink(key: ValueKey('off'))
              : Material(
                  key: const ValueKey('on'),
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () =>
                        openScreen(context, SurahReader(surah: s, ayah: a)),
                    child: Container(
                      padding:
                          const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
                      decoration: BoxDecoration(
                        color: context.cs.surface.withOpacity(.96),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                            color: context.cs.primary.withOpacity(.55)),
                        boxShadow: [
                          BoxShadow(
                              color: context.cs.primary.withOpacity(.28),
                              blurRadius: 16)
                        ],
                      ),
                      child: Row(children: [
                        Icon(Icons.graphic_eq, color: context.cs.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${Quran.name(s!)}  |  ${tr('Ayah')} $a',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14)),
                                Text(
                                    QuranAudio.reciters[QuranAudio.reciter] ??
                                        '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: context.muted, fontSize: 11.5)),
                              ]),
                        ),
                        IconButton(
                          onPressed: QuranAudio.toggle,
                          style: IconButton.styleFrom(
                              backgroundColor: context.cs.primary,
                              foregroundColor: context.cs.onPrimary),
                          icon: Icon(
                              QuranAudio.paused
                                  ? Icons.play_arrow_rounded
                                  : Icons.pause,
                              size: 22),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: QuranAudio.stop,
                          icon: Icon(Icons.close_rounded, color: context.muted),
                        ),
                      ]),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
