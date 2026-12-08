import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/catering_provider.dart';
import '../services/pdf_service.dart';
import '../theme/cp_design.dart';
import '../widgets/cp_widgets.dart';

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _MonthPoint {
  const _MonthPoint(this.month, this.income, this.expenses);
  final DateTime month;
  final double income, expenses;
}

class _SummaryPageState extends State<SummaryPage> {
  late DateTime selectedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    selectedMonth = DateTime(now.year, now.month, 1);
  }

  String get monthLabel => '${cpMonths[selectedMonth.month - 1]} ${selectedMonth.year}';

  String money(double value) => cpMoney(value);

  bool _sameMonth(DateTime d, DateTime m) => d.year == m.year && d.month == m.month;

  /// Same formulas as the monthly report: income = sum of amounts, expenses = sum of expense amounts.
  _MonthPoint _pointFor(CateringProvider provider, DateTime m) {
    final income = provider.works.where((w) => _sameMonth(w.date, m)).fold<double>(0, (sum, w) => sum + w.amount);
    final expenses = provider.expenses.where((e) => _sameMonth(e.date, m)).fold<double>(0, (sum, e) => sum + e.amount);
    return _MonthPoint(m, income, expenses);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CateringProvider>();
    final p = CpPalette.of(context);

    final monthlyWorks = provider.works.where((w) => _sameMonth(w.date, selectedMonth)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final monthlyExpenses = provider.expenses.where((e) => _sameMonth(e.date, selectedMonth)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final totalIncome = monthlyWorks.fold<double>(0, (sum, w) => sum + w.amount);
    final totalReceived = monthlyWorks.fold<double>(0, (sum, w) => sum + (w.amount - w.balance));
    final totalPending = monthlyWorks.fold<double>(0, (sum, w) => sum + w.balance);
    final totalExpenses = monthlyExpenses.fold<double>(0, (sum, e) => sum + e.amount);
    final netSavings = totalReceived - totalExpenses;
    final progress = totalIncome > 0 ? (totalReceived / totalIncome).clamp(0.0, 1.0) : 0.0;

    // Trend: six months ending at the selected month, and comparison with the previous month.
    final trend = [for (var i = 5; i >= 0; i--) _pointFor(provider, DateTime(selectedMonth.year, selectedMonth.month - i, 1))];
    final previous = trend[4];
    final trendHasData = trend.any((t) => t.income > 0 || t.expenses > 0);

    // Expense categories for the selected month.
    final categoryTotals = <String, double>{};
    for (final e in monthlyExpenses) {
      final key = e.category.trim().isEmpty ? 'Other' : e.category.trim();
      categoryTotals[key] = (categoryTotals[key] ?? 0) + e.amount;
    }
    final categories = categoryTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    void exportMonthly() => PdfService.exportMonthlyReport(
          monthLabel: monthLabel,
          totalIncome: totalIncome,
          totalExpenses: totalExpenses,
          netSavings: netSavings,
          works: monthlyWorks,
          expenses: monthlyExpenses,
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          CpPageHeader(
            title: 'Reports',
            subtitle: 'Income, collections and expenses',
            actions: [CpIconButton(icon: Icons.picture_as_pdf_outlined, tooltip: 'Export PDF report', onTap: exportMonthly)],
          ),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(CpSpace.pagePad, 0, CpSpace.pagePad, 32),
              children: [
                // Month selector
                CpCard(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Row(children: [
                    IconButton(tooltip: 'Previous month', icon: const Icon(Icons.chevron_left_rounded), onPressed: () => setState(() => selectedMonth = DateTime(selectedMonth.year, selectedMonth.month - 1, 1))),
                    Expanded(child: Column(children: [
                      Text(monthLabel, style: CpText.h2(context)),
                      const SizedBox(height: 4),
                      Wrap(alignment: WrapAlignment.center, spacing: 6, children: [
                        CpChip(label: '${monthlyWorks.length} works', tone: CpTone.brand, dot: false),
                        CpChip(label: '${monthlyExpenses.length} expenses', tone: CpTone.danger, dot: false),
                      ]),
                    ])),
                    IconButton(tooltip: 'Next month', icon: const Icon(Icons.chevron_right_rounded), onPressed: () => setState(() => selectedMonth = DateTime(selectedMonth.year, selectedMonth.month + 1, 1))),
                  ]),
                ),
                const SizedBox(height: CpSpace.l),

                // Hero
                CpReveal(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.hero, p.heroEnd]),
                      borderRadius: BorderRadius.circular(CpRadius.hero),
                      boxShadow: [BoxShadow(color: p.hero.withOpacity(p.dark ? 0 : .22), blurRadius: 24, offset: const Offset(0, 12))],
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('CASH IN HAND', style: TextStyle(color: Color(0xFFB8C7D6), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3)),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: CpAnimatedAmount(value: netSavings, style: TextStyle(color: netSavings < 0 ? const Color(0xFFFFB4A8) : Colors.white, fontSize: 36, fontWeight: FontWeight.w800, letterSpacing: -1.3)),
                      ),
                      const SizedBox(height: 6),
                      Text('Received collections minus recorded expenses', style: TextStyle(color: Colors.white.withOpacity(.62), fontSize: 12)),
                      const SizedBox(height: 18),
                      Container(height: 1, color: Colors.white.withOpacity(.12)),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(child: _HeroValue(label: 'Received', value: money(totalReceived), color: const Color(0xFF6FE0B0))),
                        Container(width: 1, height: 34, color: Colors.white.withOpacity(.12)),
                        const SizedBox(width: 16),
                        Expanded(child: _HeroValue(label: 'Pending', value: money(totalPending), color: const Color(0xFFFFCB78))),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height: CpSpace.xxl),

                // Monthly overview with month-over-month comparison
                CpSectionHeader(title: 'Monthly overview', subtitle: 'Compared with ${cpMonths[previous.month.month - 1]}'),
                const SizedBox(height: CpSpace.m),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _KpiCard(label: 'Total income', value: money(totalIncome), icon: Icons.account_balance_wallet_outlined, color: p.success, delta: _delta(context, totalIncome, previous.income, higherIsBetter: true))),
                  const SizedBox(width: CpSpace.m),
                  Expanded(child: _KpiCard(label: 'Expenses', value: money(totalExpenses), icon: Icons.receipt_long_outlined, color: p.danger, delta: _delta(context, totalExpenses, previous.expenses, higherIsBetter: false))),
                ]),
                const SizedBox(height: CpSpace.m),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _KpiCard(label: 'Cash in hand', value: money(netSavings), icon: Icons.savings_outlined, color: netSavings < 0 ? p.danger : p.info, footnote: totalReceived > 0 ? '${(netSavings / totalReceived * 100).round()}% of received' : null)),
                  const SizedBox(width: CpSpace.m),
                  Expanded(child: _KpiCard(label: 'Booked works', value: '${monthlyWorks.length}', icon: Icons.event_available_outlined, color: p.warning)),
                ]),
                const SizedBox(height: CpSpace.xxl),

                // Income vs expenses trend
                const CpSectionHeader(title: 'Income vs expenses', subtitle: 'Last six months'),
                const SizedBox(height: CpSpace.m),
                CpCard(
                  child: trendHasData
                      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            _LegendDot(color: p.success, label: 'Income'),
                            const SizedBox(width: 16),
                            _LegendDot(color: p.danger, label: 'Expenses'),
                          ]),
                          const SizedBox(height: CpSpace.l),
                          _TrendChart(points: trend, selected: selectedMonth),
                        ])
                      : const CpEmptyState(icon: Icons.bar_chart_rounded, title: 'No data yet', message: 'Add works and expenses to see your trend.'),
                ),
                const SizedBox(height: CpSpace.xxl),

                // Collection progress
                CpSectionHeader(title: 'Collection progress', subtitle: totalIncome > 0 ? '${(progress * 100).round()}% of income collected' : 'No income recorded this month'),
                const SizedBox(height: CpSpace.m),
                CpCard(
                  child: Column(children: [
                    CpProgress(value: progress, color: p.success, height: 10),
                    const SizedBox(height: CpSpace.l),
                    Row(children: [
                      Expanded(child: _LegendValue(label: 'Received', value: money(totalReceived), color: p.success)),
                      Expanded(child: _LegendValue(label: 'Pending', value: money(totalPending), color: p.warning)),
                    ]),
                  ]),
                ),
                const SizedBox(height: CpSpace.xxl),

                // Expense analytics
                CpSectionHeader(title: 'Expense breakdown', subtitle: categories.isEmpty ? 'No expenses this month' : 'By category · ${money(totalExpenses)}'),
                const SizedBox(height: CpSpace.m),
                if (categories.isEmpty)
                  CpCard(child: CpEmptyState(icon: Icons.pie_chart_outline_rounded, title: 'Nothing to break down', message: 'Recorded expenses for this month will be grouped here.'))
                else
                  CpCard(
                    child: Column(children: [
                      for (var i = 0; i < categories.length; i++)
                        Padding(
                          padding: EdgeInsets.only(bottom: i == categories.length - 1 ? 0 : 14),
                          child: Column(children: [
                            Row(children: [
                              Expanded(child: Text(categories[i].key, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.body(context).copyWith(fontWeight: FontWeight.w600))),
                              Text(money(categories[i].value), style: CpText.amount(context, size: 14)),
                              SizedBox(width: 44, child: Text(totalExpenses > 0 ? '${(categories[i].value / totalExpenses * 100).round()}%' : '0%', textAlign: TextAlign.end, style: CpText.caption(context))),
                            ]),
                            const SizedBox(height: 8),
                            CpProgress(value: totalExpenses > 0 ? categories[i].value / totalExpenses : 0, color: p.danger, height: 6),
                          ]),
                        ),
                    ]),
                  ),
                const SizedBox(height: CpSpace.xl),

                // Exports
                FilledButton.icon(onPressed: exportMonthly, icon: const Icon(Icons.picture_as_pdf_rounded, size: 20), label: Text('Export $monthLabel PDF report', maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => PdfService.exportAllWorksReport(works: provider.works, expenses: provider.expenses),
                  icon: const Icon(Icons.library_books_rounded, size: 20),
                  label: const Text('Export all works PDF'),
                ),
                const SizedBox(height: CpSpace.xxl),

                // Works
                CpSectionHeader(title: 'Works this month', subtitle: '${monthlyWorks.length} bookings · ${money(totalIncome)} total value'),
                const SizedBox(height: CpSpace.m),
                if (monthlyWorks.isEmpty)
                  CpCard(child: CpEmptyState(icon: Icons.event_busy_outlined, title: 'No works this month', message: 'Bookings for this month will appear here.'))
                else
                  ...monthlyWorks.map((work) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: CpCard(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            CpIconBadge(icon: work.icon, size: 42),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(work.venue, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.body(context).copyWith(fontWeight: FontWeight.w700, fontSize: 15)),
                              const SizedBox(height: 3),
                              Text('${work.dateText} · ${work.eventType}', maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context)),
                              const SizedBox(height: 3),
                              Text('Balance ${money(work.balance)}', style: CpText.caption(context).copyWith(fontWeight: FontWeight.w600, color: work.balance > 0 ? p.warning : p.success)),
                            ])),
                            const SizedBox(width: 10),
                            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text(money(work.amount), style: CpText.amount(context, size: 15)),
                              const SizedBox(height: 6),
                              CpChip(label: work.status, tone: work.isPaid ? CpTone.success : CpTone.warning),
                            ]),
                          ]),
                        ),
                      )),
                const SizedBox(height: CpSpace.xl),

                // Expenses
                CpSectionHeader(title: 'Expenses this month', subtitle: '${monthlyExpenses.length} records · ${money(totalExpenses)} total'),
                const SizedBox(height: CpSpace.m),
                if (monthlyExpenses.isEmpty)
                  CpCard(child: CpEmptyState(icon: Icons.receipt_long_outlined, title: 'No expenses this month', message: 'Recorded expenses will appear here.'))
                else
                  ...monthlyExpenses.map((expense) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: CpCard(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            CpIconBadge(icon: expense.icon, color: p.danger, size: 42),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(expense.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.body(context).copyWith(fontWeight: FontWeight.w700, fontSize: 15)),
                              const SizedBox(height: 3),
                              Text('${expense.dateText} · ${expense.category}', maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context)),
                            ])),
                            const SizedBox(width: 10),
                            Text('-${money(expense.amount)}', style: CpText.amount(context, size: 15, color: p.danger)),
                          ]),
                        ),
                      )),
                const SizedBox(height: CpSpace.xxl),

                // Danger zone
                CpCard(
                  color: p.tint(p.danger, .05),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(Icons.warning_amber_rounded, color: p.danger, size: 20),
                      const SizedBox(width: 8),
                      Text('Danger zone', style: CpText.h2(context).copyWith(color: p.danger)),
                    ]),
                    const SizedBox(height: 6),
                    Text('Reset and clear all booked catering works, received payments, and recorded expenses.', style: CpText.caption(context)),
                    const SizedBox(height: CpSpace.m),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: p.danger, side: BorderSide(color: p.danger.withOpacity(.6))),
                      icon: const Icon(Icons.delete_forever_rounded, size: 20),
                      label: const Text('Reset / clear all records'),
                      onPressed: () => _showClearAllDataDialog(context),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _delta(BuildContext context, double current, double previous, {required bool higherIsBetter}) {
    final p = CpPalette.of(context);
    if (previous <= 0) {
      return CpChip(label: current > 0 ? 'New' : '—', tone: CpTone.neutral, dot: false);
    }
    final change = (current - previous) / previous * 100;
    final up = change >= 0;
    final good = higherIsBetter ? up : !up;
    return CpChip(
      label: '${up ? '+' : ''}${change.round()}%',
      tone: change.abs() < 0.5 ? CpTone.neutral : (good ? CpTone.success : CpTone.danger),
      icon: up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
    );
  }

  // --- Clear All Data Dialog (behaviour unchanged) ---
  void _showClearAllDataDialog(BuildContext context) {
    final p = CpPalette.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(children: [
          Icon(Icons.warning_amber_rounded, color: p.danger, size: 24),
          const SizedBox(width: 8),
          const Expanded(child: Text('Clear all records?')),
        ]),
        content: const Text('This will permanently delete all catering works, cash collections, and expenses from the application.\n\nThis action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: p.danger, foregroundColor: Colors.white, minimumSize: const Size(0, 44)),
            onPressed: () {
              final provider = context.read<CateringProvider>();
              // Provider-ൽ ഉള്ള works-ഉം expenses-ഉം ഒന്നിച്ച് ക്ലിയർ ചെയ്യുന്നു
              provider.works.clear();
              provider.expenses.clear();
              // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
              provider.notifyListeners();

              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All data has been reset successfully!')),
              );
            },
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
  }
}

// --- Supporting widgets ---

class _HeroValue extends StatelessWidget {
  const _HeroValue({required this.label, required this.value, required this.color});
  final String label, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(.62), fontSize: 11)),
          const SizedBox(height: 2),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -.3))),
        ])),
      ]);
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value, required this.icon, required this.color, this.delta, this.footnote});
  final String label, value;
  final IconData icon;
  final Color color;
  final Widget? delta;
  final String? footnote;
  @override
  Widget build(BuildContext context) => CpCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [CpIconBadge(icon: icon, color: color, size: 34), const Spacer(), if (delta != null) delta!]),
          const SizedBox(height: 14),
          CpMetric(label: label, value: value, caption: footnote),
        ]),
      );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: CpText.caption(context)),
      ]);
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

/// Grouped bar chart built from real monthly totals. Heights animate in once.
class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.points, required this.selected});
  final List<_MonthPoint> points;
  final DateTime selected;

  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    var maxValue = 0.0;
    for (final pt in points) {
      if (pt.income > maxValue) maxValue = pt.income;
      if (pt.expenses > maxValue) maxValue = pt.expenses;
    }
    const chartHeight = 120.0;
    return Column(children: [
      SizedBox(
        height: chartHeight,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final pt in points)
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  final incomeH = maxValue > 0 ? pt.income / maxValue * chartHeight * t : 0.0;
                  final expenseH = maxValue > 0 ? pt.expenses / maxValue * chartHeight * t : 0.0;
                  return Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Container(width: 10, height: incomeH < 2 && pt.income > 0 ? 2 : incomeH, decoration: BoxDecoration(color: p.success, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))),
                    const SizedBox(width: 3),
                    Container(width: 10, height: expenseH < 2 && pt.expenses > 0 ? 2 : expenseH, decoration: BoxDecoration(color: p.danger, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))),
                  ]);
                },
              ),
            ),
        ]),
      ),
      Container(height: 1, margin: const EdgeInsets.only(top: 6, bottom: 8), color: p.border),
      Row(children: [
        for (final pt in points)
          Expanded(
            child: Text(
              cpMonthShort(pt.month.month),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, fontWeight: (pt.month.year == selected.year && pt.month.month == selected.month) ? FontWeight.w800 : FontWeight.w500, color: (pt.month.year == selected.year && pt.month.month == selected.month) ? p.ink : p.faint),
            ),
          ),
      ]),
    ]);
  }
}
