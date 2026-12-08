import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/catering_models.dart';
import '../providers/catering_provider.dart';
import '../theme/cp_design.dart';
import '../widgets/cp_widgets.dart';
import 'calendar_page.dart';
import 'settings_page.dart';
import 'work_details_page.dart';

class HomeDashboardPage extends StatefulWidget {
  const HomeDashboardPage({super.key});
  @override
  State<HomeDashboardPage> createState() => _HomeDashboardPageState();
}

class _HomeDashboardPageState extends State<HomeDashboardPage> {
  DateTime? _selectedMonth; // null means All time

  Future<void> _chooseMonth(CateringProvider provider) async {
    final months = provider.moneyFlowMonths;
    final selected = await showModalBottomSheet<DateTime>(
      context: context,
      builder: (sheetContext) {
        final p = CpPalette.of(sheetContext);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(sheetContext).size.height * .6),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Select month', style: CpText.h2(sheetContext))),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: months.length,
                  itemBuilder: (context, index) {
                    final month = months[index];
                    final active = _selectedMonth != null && _selectedMonth!.year == month.year && _selectedMonth!.month == month.month;
                    return ListTile(
                      title: Text('${cpMonths[month.month - 1]} ${month.year}', style: TextStyle(fontWeight: active ? FontWeight.w800 : FontWeight.w600)),
                      trailing: active ? Icon(Icons.check_circle_rounded, color: p.brand) : null,
                      onTap: () => Navigator.pop(sheetContext, month),
                    );
                  },
                ),
              ),
            ]),
          ),
        );
      },
    );
    if (selected != null && mounted) setState(() => _selectedMonth = selected);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CateringProvider>();
    final p = CpPalette.of(context);
    final received = provider.receivedAmount;
    final pending = provider.pendingAmount;
    final expenses = provider.totalExpenses;
    final cashInHand = received - expenses;
    final flow = provider.moneyFlowForMonth(_selectedMonth);
    final totalIncome = provider.totalIncome;
    final works = provider.works.toList()..sort((a, b) => b.date.compareTo(a.date));
    final recentWorks = works.take(4).toList();
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Good morning' : now.hour < 17 ? 'Good afternoon' : 'Good evening';
    final collected = totalIncome > 0 ? (received / totalIncome).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(CpSpace.pagePad, CpSpace.l, CpSpace.pagePad, 28),
          children: [
            CpReveal(
              child: Row(children: [
                Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(color: const Color(0xFF071B33), borderRadius: BorderRadius.circular(14), border: Border.all(color: p.gold.withOpacity(.7), width: 1)),
                  child: ClipRRect(borderRadius: BorderRadius.circular(13), child: Padding(padding: const EdgeInsets.all(2), child: Image.asset('assets/branding/caterpro_mark.png', fit: BoxFit.contain))),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(greeting, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context)),
                  const SizedBox(height: 2),
                  Text('CaterPro', maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.title(context).copyWith(fontSize: 22)),
                ])),
                CpIconButton(icon: Icons.calendar_month_rounded, tooltip: 'Calendar', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarPage()))),
                const SizedBox(width: 8),
                CpIconButton(icon: Icons.settings_outlined, tooltip: 'Settings', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()))),
              ]),
            ),
            const SizedBox(height: CpSpace.xl),
            CpReveal(index: 1, child: _HeroCard(cashInHand: cashInHand, received: received, pending: pending, month: '${cpMonths[now.month - 1]} ${now.year}')),
            const SizedBox(height: CpSpace.xl),
            CpReveal(
              index: 2,
              child: _MoneyFlowCard(
                selectedMonth: _selectedMonth,
                income: flow['income']!,
                expenses: flow['expenses']!,
                savings: flow['savings']!,
                pending: flow['pending']!,
                onSelectAll: () => setState(() => _selectedMonth = null),
                onSelectMonths: () => _chooseMonth(provider),
              ),
            ),
            const SizedBox(height: CpSpace.xxl),
            const CpSectionHeader(title: 'Financial snapshot', subtitle: 'All-time totals'),
            const SizedBox(height: CpSpace.m),
            CpReveal(index: 3, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _SnapshotTile(label: 'Total income', value: cpMoney(totalIncome), icon: Icons.account_balance_wallet_outlined, color: p.success)),
              const SizedBox(width: CpSpace.m),
              Expanded(child: _SnapshotTile(label: 'Expenses', value: cpMoney(expenses), icon: Icons.receipt_long_outlined, color: p.danger)),
            ])),
            const SizedBox(height: CpSpace.m),
            CpReveal(index: 4, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _SnapshotTile(label: 'Booked works', value: '${provider.totalWorksCount}', icon: Icons.event_available_outlined, color: p.info)),
              const SizedBox(width: CpSpace.m),
              Expanded(child: _SnapshotTile(label: 'Outstanding', value: cpMoney(pending), icon: Icons.hourglass_bottom_rounded, color: p.warning)),
            ])),
            const SizedBox(height: CpSpace.xxl),
            const CpSectionHeader(title: 'Collection progress', subtitle: 'Received against total billed'),
            const SizedBox(height: CpSpace.m),
            CpReveal(
              index: 5,
              child: CpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(totalIncome > 0 ? '${(collected * 100).round()}% collected' : 'No income yet', style: CpText.h2(context))),
                  if (totalIncome > 0) CpChip(label: pending > 0 ? 'Pending ${cpMoney(pending)}' : 'All received', tone: pending > 0 ? CpTone.warning : CpTone.success),
                ]),
                const SizedBox(height: CpSpace.m),
                CpProgress(value: collected, color: p.success, height: 10),
                const SizedBox(height: CpSpace.l),
                Row(children: [
                  Expanded(child: _LegendValue(label: 'Received', value: cpMoney(received), color: p.success)),
                  Expanded(child: _LegendValue(label: 'Pending', value: cpMoney(pending), color: p.warning)),
                ]),
              ])),
            ),
            const SizedBox(height: CpSpace.xxl),
            CpSectionHeader(title: 'Recent works', subtitle: 'Latest event bookings', trailing: Text('${provider.works.length} total', style: CpText.caption(context))),
            const SizedBox(height: CpSpace.m),
            if (recentWorks.isEmpty)
              CpCard(child: CpEmptyState(icon: Icons.event_note_outlined, title: 'Your next event starts here', message: 'Tap the + button to add your first work.'))
            else
              ...List.generate(recentWorks.length, (i) => Padding(padding: const EdgeInsets.only(bottom: 10), child: CpReveal(index: 6 + i, child: _RecentWorkTile(work: recentWorks[i])))),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.cashInHand, required this.received, required this.pending, required this.month});
  final double cashInHand, received, pending;
  final String month;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    const soft = Color(0xFFB8C7D6);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.hero, p.heroEnd]),
        borderRadius: BorderRadius.circular(CpRadius.hero),
        border: Border.all(color: Colors.white.withOpacity(p.dark ? .06 : 0)),
        boxShadow: [BoxShadow(color: p.hero.withOpacity(p.dark ? 0 : .22), blurRadius: 24, offset: const Offset(0, 12))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('CASH IN HAND', style: TextStyle(color: soft, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.white.withOpacity(.10), borderRadius: BorderRadius.circular(CpRadius.chip)), child: Text(month, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
        ]),
        const SizedBox(height: 14),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: CpAnimatedAmount(value: cashInHand, style: TextStyle(color: cashInHand < 0 ? const Color(0xFFFFB4A8) : Colors.white, fontSize: 38, fontWeight: FontWeight.w800, letterSpacing: -1.4)),
        ),
        const SizedBox(height: 6),
        Text('Received payments minus recorded expenses', style: TextStyle(color: Colors.white.withOpacity(.62), fontSize: 12)),
        const SizedBox(height: 20),
        Container(height: 1, color: Colors.white.withOpacity(.12)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _HeroStat(label: 'Received', value: cpMoney(received), icon: Icons.south_west_rounded, color: const Color(0xFF6FE0B0))),
          Container(width: 1, height: 36, color: Colors.white.withOpacity(.12)),
          const SizedBox(width: 16),
          Expanded(child: _HeroStat(label: 'Pending', value: cpMoney(pending), icon: Icons.schedule_rounded, color: const Color(0xFFFFCB78))),
        ]),
      ]),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value, required this.icon, required this.color});
  final String label, value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 32, height: 32, decoration: BoxDecoration(color: color.withOpacity(.15), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 16)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(.62), fontSize: 11)),
          const SizedBox(height: 2),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -.3))),
        ])),
      ]);
}

class _MoneyFlowCard extends StatelessWidget {
  const _MoneyFlowCard({required this.selectedMonth, required this.income, required this.expenses, required this.savings, required this.pending, required this.onSelectAll, required this.onSelectMonths});
  final DateTime? selectedMonth;
  final double income, expenses, savings, pending;
  final VoidCallback onSelectAll, onSelectMonths;

  String _percent(double value) => income > 0 ? '${(value / income * 100).round()}%' : '0%';

  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return CpCard(
      padding: const EdgeInsets.all(CpSpace.l),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Money flow', style: CpText.h2(context))),
          PopupMenuButton<String>(
            tooltip: 'Choose all time or a month',
            onSelected: (value) { if (value == 'all') onSelectAll(); if (value == 'months') onSelectMonths(); },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'all', child: Text('All time')),
              PopupMenuItem(value: 'months', child: Text('Choose month')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(CpRadius.chip)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(selectedMonth == null ? 'All time' : '${cpMonthShort(selectedMonth!.month)} ${selectedMonth!.year}', style: TextStyle(color: p.ink, fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(width: 4),
                Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: p.muted),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: CpSpace.l),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          SizedBox(
            width: 112, height: 112,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => CustomPaint(
                painter: _DonutPainter(values: [expenses, savings > 0 ? savings : 0, pending], colors: [p.danger, p.info, p.warning], trackColor: p.surfaceAlt, progress: t),
                child: child,
              ),
              child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Income', style: CpText.caption(context).copyWith(fontSize: 11)),
                const SizedBox(height: 2),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: FittedBox(fit: BoxFit.scaleDown, child: Text(cpMoney(income), style: CpText.amount(context, size: 14)))),
              ])),
            ),
          ),
          const SizedBox(width: CpSpace.l),
          Expanded(child: Column(children: [
            _LegendRow(label: 'Expenses', amount: cpMoney(expenses), percent: _percent(expenses), color: p.danger),
            const SizedBox(height: 10),
            _LegendRow(label: 'Savings', amount: cpMoney(savings), percent: _percent(savings), color: p.info),
            const SizedBox(height: 10),
            _LegendRow(label: 'Pending', amount: cpMoney(pending), percent: _percent(pending), color: p.warning),
          ])),
        ]),
        if (savings < 0) Padding(
          padding: const EdgeInsets.only(top: CpSpace.m),
          child: Text('Expenses exceed received payments by ${cpMoney(savings.abs())}.', style: CpText.caption(context).copyWith(color: p.danger, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.label, required this.amount, required this.percent, required this.color});
  final String label, amount, percent;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context))),
        const SizedBox(width: 6),
        Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(amount, maxLines: 1, style: CpText.amount(context, size: 13)))),
        const SizedBox(width: 6),
        SizedBox(width: 34, child: Text(percent, textAlign: TextAlign.end, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700))),
      ]);
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.values, required this.colors, required this.trackColor, required this.progress});
  final List<double> values;
  final List<Color> colors;
  final Color trackColor;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * .12;
    final center = size.center(Offset.zero);
    final radius = (size.width - stroke) / 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(center, radius, Paint()..color = trackColor..style = PaintingStyle.stroke..strokeWidth = stroke);
    final total = values.fold<double>(0, (a, b) => a + (b > 0 ? b : 0));
    if (total <= 0) return;
    const gap = .04;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final v = values[i] > 0 ? values[i] : 0.0;
      if (v == 0) continue;
      final full = v / total * math.pi * 2;
      final sweep = math.max(0.0, full - gap) * progress;
      canvas.drawArc(bounds, start + gap / 2, sweep, false, Paint()..color = colors[i]..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.round);
      start += full;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.values != values || old.colors != colors || old.trackColor != trackColor || old.progress != progress;
}

class _SnapshotTile extends StatelessWidget {
  const _SnapshotTile({required this.label, required this.value, required this.icon, required this.color});
  final String label, value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => CpCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CpIconBadge(icon: icon, color: color, size: 36),
          const SizedBox(height: 14),
          CpMetric(label: label, value: value),
        ]),
      );
}

class _LegendValue extends StatelessWidget {
  const _LegendValue({required this.label, required this.value, required this.color});
  final String label, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: CpText.caption(context)),
          const SizedBox(height: 2),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, maxLines: 1, style: CpText.amount(context, size: 16))),
        ])),
      ]);
}

class _RecentWorkTile extends StatelessWidget {
  const _RecentWorkTile({required this.work});
  final WorkItem work;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return CpCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WorkDetailsPage(workId: work.id))),
      child: Row(children: [
        CpIconBadge(icon: work.icon, color: p.brand, size: 44),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(work.venue, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.body(context).copyWith(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 3),
          Text('${work.eventType}  ·  ${work.dateText}', maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context)),
        ])),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(cpMoney(work.amount), style: CpText.amount(context, size: 15)),
          const SizedBox(height: 6),
          CpChip(label: work.isPaid ? 'Paid' : 'Pending', tone: work.isPaid ? CpTone.success : CpTone.warning),
        ]),
      ]),
    );
  }
}
