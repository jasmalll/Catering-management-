import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cater_pro/theme/cp_design.dart';
import 'package:cater_pro/theme/cp_theme.dart';
import 'package:cater_pro/widgets/cp_widgets.dart';

Widget _host(Brightness brightness) => MaterialApp(
      theme: buildCaterProTheme(Brightness.light),
      darkTheme: buildCaterProTheme(Brightness.dark),
      themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(
        body: ListView(children: const [
          CpCard(child: Text('Card')),
          CpChip(label: 'Paid', tone: CpTone.success),
          CpMetric(label: 'Income', value: '₹1,000'),
          CpEmptyState(icon: Icons.event_note_outlined, title: 'Empty', message: 'Nothing here'),
        ]),
      ),
    );

void main() {
  test('cpMoney formats with Indian grouping and no decimals', () {
    expect(cpMoney(0), '₹0');
    expect(cpMoney(1234567), '₹12,34,567');
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('design system components render in $brightness mode', (tester) async {
      await tester.pumpWidget(_host(brightness));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Card'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Empty'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
