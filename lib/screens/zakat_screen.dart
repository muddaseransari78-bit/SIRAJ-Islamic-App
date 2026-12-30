import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/i18n.dart';
import '../core/ui.dart';

class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});
  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  static const _labels = [
    'Cash & bank savings',
    'Gold (grams)',
    'Gold price per gram',
    'Silver (grams)',
    'Silver price per gram',
    'Investments / business stock',
    'Debts you owe (minus)',
  ];
  final List<TextEditingController> _c =
      List<TextEditingController>.generate(7, (_) => TextEditingController());

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(int i) =>
      double.tryParse(_c[i].text.trim().replaceAll(',', '')) ?? 0;

  @override
  Widget build(BuildContext context) {
    final wealth = _v(0) + _v(1) * _v(2) + _v(3) * _v(4) + _v(5) - _v(6);
    final nisab = _v(4) > 0 ? 612.36 * _v(4) : null; // 612.36 g chandi
    final due = nisab != null && wealth >= nisab;
    final zakat = due ? wealth * 0.025 : 0.0;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Zakat calculator'))),
      body: AppBg(
        child: ListView(padding: EdgeInsets.all(16), children: [
          PageHero(
              icon: Icons.calculate_outlined,
              title: tr('Zakat calculator'),
              sub: tr('Work out your Zakat in a few taps.')),
          FadeSlide(
            child: Text(
                tr('Enter your amounts in your own currency. The Nisab is based on the price of 612.36 g of silver, so the silver price is required.'),
                style: TextStyle(color: context.muted, fontSize: 12)),
          ),
          SizedBox(height: 12),
          for (int i = 0; i < _labels.length; i++)
            FadeSlide(
              index: i,
              child: Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: _c[i],
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: tr(_labels[i])),
                ),
              ),
            ),
          SizedBox(height: 6),
          AnimatedContainer(
            duration: Duration(milliseconds: 350),
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color:
                  due ? context.cs.primary.withOpacity(.2) : context.cs.surface,
              border: Border.all(
                  color: due ? context.cs.primary : context.cs.outline),
            ),
            child: Column(children: [
              Text(
                  '${tr('Total zakatable wealth')}: ${wealth.toStringAsFixed(2)}'),
              Text(
                  nisab == null
                      ? 'Nisab: enter the silver price'
                      : 'Nisab: ${nisab.toStringAsFixed(2)}',
                  style: TextStyle(color: context.muted, fontSize: 12)),
              SizedBox(height: 10),
              Text(
                  nisab == null
                      ? '-'
                      : (due
                          ? 'Zakat due: ${zakat.toStringAsFixed(2)}'
                          : 'Zakat is not due (below the Nisab)'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: due ? context.cs.primary : null)),
              SizedBox(height: 8),
              Text(
                  tr('Calculation: 2.5%. For a ruling, please ask a qualified scholar.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted, fontSize: 11)),
            ]),
          ),
        ]),
      ),
    );
  }
}
