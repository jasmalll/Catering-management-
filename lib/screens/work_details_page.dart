import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/catering_models.dart';
import '../providers/catering_provider.dart';
import '../services/pdf_service.dart';

class WorkDetailsPage extends StatelessWidget {
  const WorkDetailsPage({super.key, required this.workId});
  final String workId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<CateringProvider>();
    final matches = provider.works.where((w) => w.id == workId);
    if (matches.isEmpty) return Scaffold(appBar: AppBar(title: const Text('Work details')), body: const Center(child: Text('This work is no longer available.')));
    final WorkItem work = matches.first;
    final paid = work.amount - work.balance;
    return Scaffold(
      appBar: AppBar(title: const Text('Work Details'), actions: [IconButton(tooltip: 'Export invoice', onPressed: () => PdfService.exportWorkInvoice(work), icon: const Icon(Icons.picture_as_pdf_outlined))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 28), children: [
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: theme.colorScheme.primary, borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('WORK #${work.number}', style: TextStyle(color: theme.colorScheme.onPrimary.withOpacity(.75), fontWeight: FontWeight.w800, letterSpacing: 1)),
          const SizedBox(height: 9), Text(work.venue, style: TextStyle(color: theme.colorScheme.onPrimary, fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5), Text(work.location, style: TextStyle(color: theme.colorScheme.onPrimary.withOpacity(.8))),
          const SizedBox(height: 16), Row(children: [Icon(work.isPaid ? Icons.check_circle : Icons.pending, color: theme.colorScheme.onPrimary, size: 18), const SizedBox(width: 7), Text(work.status, style: TextStyle(color: theme.colorScheme.onPrimary, fontWeight: FontWeight.w800))]),
        ])),
        const SizedBox(height: 18),
        _section(context, 'Event information', [
          _row(context, Icons.event, 'Work date', work.dateText), _row(context, Icons.category_outlined, 'Event type', work.eventType),
          _row(context, Icons.schedule, 'Reporting time', work.reportingTime), _row(context, Icons.groups_outlined, 'Pax / General', work.paxCount),
          if (work.note.trim().isNotEmpty) _row(context, Icons.notes, 'Notes / Phone', work.note),
        ]),
        const SizedBox(height: 14),
        _section(context, 'Payment summary', [
          _row(context, Icons.account_balance_wallet_outlined, 'Total amount', '₹${work.amount.toStringAsFixed(2)}'),
          _row(context, Icons.payments_outlined, 'Received amount', '₹${paid.toStringAsFixed(2)}'),
          _row(context, Icons.hourglass_bottom, 'Pending balance', '₹${work.balance.toStringAsFixed(2)}', highlight: work.balance > 0),
        ]),
        const SizedBox(height: 18),
        FilledButton.icon(onPressed: () => PdfService.exportWorkInvoice(work), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Generate work invoice')),
      ]),
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: Theme.of(context).dividerColor)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)), const SizedBox(height: 10), ...children]));
  Widget _row(BuildContext context, IconData icon, String label, String value, {bool highlight = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [Icon(icon, size: 19, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 11), Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color))), const SizedBox(width: 8), Flexible(child: Text(value, textAlign: TextAlign.end, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: highlight ? Colors.orange.shade800 : null)))]));
}
