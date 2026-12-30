import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/i18n.dart';
import 'package:flutter/services.dart';
import '../core/asma.dart';
import '../core/ui.dart';

class AsmaScreen extends StatelessWidget {
  const AsmaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final today = asmaUlHusna[
        DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays %
            99];
    return Scaffold(
      appBar: AppBar(title: Text(tr('99 Names of Allah'))),
      body: AppBg(
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: FadeSlide(
                child: Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(colors: [
                      context.cs.primary.withOpacity(.95),
                      Color.lerp(context.cs.primary, Colors.black, .4)!
                    ]),
                  ),
                  child: Column(children: [
                    Text(tr('Name of the day'),
                        style: TextStyle(
                            color: context.cs.onPrimary.withOpacity(.85))),
                    SizedBox(height: 6),
                    Text(today[0],
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontSize: 38,
                            height: 1.6,
                            color: context.cs.onPrimary)),
                    if (langId.value == 'en')
                      Text('${today[1]}  |  ${today[2]}',
                          style: TextStyle(
                              color: context.cs.onPrimary.withOpacity(.9)))
                    else if (langId.value == 'ur' &&
                        asmaUrdu.length == asmaUlHusna.length)
                      Text(asmaUrdu[asmaUlHusna.indexOf(today)],
                          style: TextStyle(
                              color: context.cs.onPrimary.withOpacity(.9))),
                  ]),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: fitRatio(context, 1.0)),
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  final n = asmaUlHusna[i];
                  final en = langId.value == 'en';
                  final l1 = en ? n[1] : '';
                  final l2 = en
                      ? n[2]
                      : (langId.value == 'ur' &&
                              asmaUrdu.length == asmaUlHusna.length
                          ? asmaUrdu[i]
                          : '');
                  return FadeSlide(
                    index: i < 8 ? i : 0,
                    child: SCard(
                      padding: EdgeInsets.all(10),
                      onTap: () async {
                        await Clipboard.setData(ClipboardData(
                            text: l1.isEmpty
                                ? '${n[0]}${l2.isEmpty ? '' : ' - $l2'}'
                                : '${n[0]} - $l1 ($l2)'));
                        if (context.mounted) context.toast(tr('Copied'));
                      },
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${i + 1}',
                                style: TextStyle(
                                    color: context.muted, fontSize: 11)),
                            // one line each, scaled down when long, so a card can never overflow
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(n[0],
                                  maxLines: 1,
                                  textDirection: TextDirection.rtl,
                                  style: TextStyle(
                                      fontSize: 24,
                                      height: 1.6,
                                      color: context.cs.primary)),
                            ),
                            if (l1.isNotEmpty)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(l1,
                                    maxLines: 1,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13)),
                              ),
                            if (l2.isNotEmpty)
                              Flexible(
                                child: Text(l2,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: context.muted, fontSize: 11)),
                              ),
                          ]),
                    ),
                  );
                },
                childCount: asmaUlHusna.length,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
