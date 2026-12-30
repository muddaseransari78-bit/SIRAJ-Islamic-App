import '../core/i18n.dart';
import 'dart:convert';
import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:http/http.dart' as http;
import '../core/ui.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];
  DateTime _m = DateTime(DateTime.now().year, DateTime.now().month);
  late Future<List<Map<String, dynamic>>> _f = _load(_m);
  int? _sel = DateTime.now().day;

  Future<List<Map<String, dynamic>>> _load(DateTime m) async {
    final r = await http
        .get(Uri.https(
            'api.aladhan.com', '/v1/gToHCalendar/${m.month}/${m.year}'))
        .timeout(Duration(seconds: 15));
    if (r.statusCode != 200)
      throw Exception(
          '${tr('Could not load')}. ${tr('Please check your internet connection.')}');
    final list = jsonDecode(r.body)['data'] as List;
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  void _shift(int d) {
    setState(() {
      _m = DateTime(_m.year, _m.month + d);
      _sel = null;
      _f = _load(_m);
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Hijri Calendar'))),
      body: AppBg(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _f,
          builder: (context, snap) {
            final header = Row(children: [
              IconButton(
                  onPressed: () => _shift(-1), icon: Icon(Icons.chevron_left)),
              Expanded(
                child: Column(children: [
                  Text('${tr(_months[_m.month - 1])} ${_m.year}',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  if (snap.hasData && snap.data!.isNotEmpty)
                    Text(
                        '${snap.data!.first['hijri']['month']['en']} ${snap.data!.first['hijri']['year']} AH',
                        style: TextStyle(color: context.cs.primary)),
                ]),
              ),
              IconButton(
                  onPressed: () => _shift(1), icon: Icon(Icons.chevron_right)),
            ]);
            if (snap.connectionState != ConnectionState.done) {
              return Column(children: [
                header,
                Expanded(child: Center(child: CircularProgressIndicator()))
              ]);
            }
            if (snap.hasError) {
              return Column(children: [
                header,
                Expanded(
                    child: Center(
                        child: Text(
                            '${snap.error}'.replaceFirst('Exception: ', ''),
                            textAlign: TextAlign.center))),
              ]);
            }
            final days = snap.data!;
            final offset = DateTime(_m.year, _m.month, 1).weekday % 7;
            final isThisMonth = now.year == _m.year && now.month == _m.month;
            Map<String, dynamic>? selData;
            if (_sel != null && _sel! >= 1 && _sel! <= days.length)
              selData = days[_sel! - 1];
            final holidays = selData == null
                ? <dynamic>[]
                : (selData['hijri']['holidays'] as List? ?? []);
            return ListView(padding: EdgeInsets.all(16), children: [
              PageHero(
                  icon: Icons.calendar_month_outlined,
                  title: tr('Calendar'),
                  sub: tr(
                      'Hijri and Gregorian dates with important Islamic days.')),
              header,
              Row(children: [
                for (final w in (langId.value == 'ur'
                    ? ['ا', 'پ', 'م', 'ب', 'ج', 'ج', 'ہ']
                    : langId.value == 'ar'
                        ? ['ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س']
                        : ['S', 'M', 'T', 'W', 'T', 'F', 'S']))
                  Expanded(
                      child: Center(
                          child: Text(w,
                              style: TextStyle(
                                  color: context.muted,
                                  fontWeight: FontWeight.w700)))),
              ]),
              SizedBox(height: 6),
              FadeSlide(
                child: GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  childAspectRatio: fitRatio(context, .72),
                  children: [
                    for (int i = 0; i < offset; i++) SizedBox.shrink(),
                    for (int i = 0; i < days.length; i++)
                      _cell(context, i + 1, days[i],
                          isThisMonth && now.day == i + 1, _sel == i + 1),
                  ],
                ),
              ),
              SizedBox(height: 12),
              if (selData != null)
                SCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${_sel} ${tr(_months[_m.month - 1])}  =  ${selData['hijri']['day']} ${selData['hijri']['month']['en']} ${selData['hijri']['year']} AH',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                        SizedBox(height: 6),
                        if (holidays.isEmpty)
                          Text(tr('No special days'),
                              style: TextStyle(color: context.muted))
                        else
                          for (final h in holidays)
                            Row(children: [
                              Icon(Icons.star,
                                  size: 16, color: context.cs.primary),
                              SizedBox(width: 8),
                              Expanded(child: Text('$h')),
                            ]),
                      ]),
                ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, int g, Map<String, dynamic> e, bool today,
      bool sel) {
    final hol = (e['hijri']['holidays'] as List? ?? []).isNotEmpty;
    return GestureDetector(
      onTap: () => setState(() => _sel = g),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200),
        margin: EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: sel
              ? context.cs.primary
              : today
                  ? context.cs.primary.withOpacity(.2)
                  : context.cs.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.cs.outline.withOpacity(.6)),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$g',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: sel ? context.cs.onPrimary : context.cs.onSurface)),
          Text('${e['hijri']['day']}',
              style: TextStyle(
                  fontSize: 11,
                  color: sel
                      ? context.cs.onPrimary.withOpacity(.85)
                      : context.cs.primary)),
          Container(
            width: 5,
            height: 5,
            margin: EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hol
                    ? (sel ? context.cs.onPrimary : Colors.orange)
                    : Colors.transparent),
          ),
        ]),
      ),
    );
  }
}
