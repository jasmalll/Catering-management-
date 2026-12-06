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
    final scheme = theme.colorScheme;
    final provider = context.watch<CateringProvider>();
    final matches = provider.works.where((w) => w.id == workId);
    if (matches.isEmpty) return Scaffold(appBar: AppBar(title: const Text('Work Details')), body: const Center(child: Text('This work is no longer available.')));
    final WorkItem work = matches.first;
    final received = work.amount - work.balance;
    final paid = work.balance <= 0;
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Work Details'), actions: [
        Padding(padding: const EdgeInsets.only(right: 8), child: IconButton.filledTonal(tooltip: 'Export PDF', onPressed: () => PdfService.exportWorkInvoice(work), icon: const Icon(Icons.picture_as_pdf_rounded))),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: dark ? [const Color(0xFF075E43), const Color(0xFF123D30)] : [const Color(0xFF087653), const Color(0xFF064B37)]),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [BoxShadow(color: scheme.primary.withOpacity(.18), blurRadius: 20, offset: const Offset(0, 9))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.white.withOpacity(.16), borderRadius: BorderRadius.circular(30)), child: Text('WORK #${work.number}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: .5))),
            const SizedBox(height: 14),
            Text(work.venue, style: const TextStyle(color: Colors.white, fontSize: 25, height: 1.12, fontWeight: FontWeight.w900, letterSpacing: -.5)),
            const SizedBox(height: 9),
            Row(children: [const Icon(Icons.location_on_rounded, color: Colors.white, size: 19), const SizedBox(width: 5), Expanded(child: Text(work.location, style: TextStyle(color: Colors.white.withOpacity(.88), fontSize: 14, fontWeight: FontWeight.w600)))]),
            const SizedBox(height: 18),
            Container(height: 1, color: Colors.white.withOpacity(.18)),
            const SizedBox(height: 14),
            Row(children: [Icon(paid ? Icons.check_circle_rounded : Icons.pending_rounded, color: Colors.white, size: 20), const SizedBox(width: 8), Text(paid ? 'Paid' : 'Pending', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)), const Spacer(), Text('₹${work.amount.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19))]),
          ]),
        ),
        const SizedBox(height: 18),
        _section(context, icon: Icons.event_available_rounded, title: 'Event Information', subtitle: 'Event details at a glance', child: Column(children: [
          Row(children: [Expanded(child: _infoTile(context, Icons.calendar_month_rounded, 'Work Date', work.dateText)), const SizedBox(width: 10), Expanded(child: _infoTile(context, Icons.celebration_outlined, 'Event Type', work.eventType))]),
          const SizedBox(height: 12),
          Row(children: [Expanded(child: _infoTile(context, Icons.access_time_rounded, 'Reporting Time', work.reportingTime)), const SizedBox(width: 10), Expanded(child: _infoTile(context, Icons.groups_rounded, 'Plates / General', work.paxCount))]),
          if (work.note.trim().isNotEmpty) ...[const SizedBox(height: 12), _infoTile(context, Icons.notes_rounded, 'Notes', work.note, fullWidth: true)],
        ])),
        const SizedBox(height: 14),
        _section(context, icon: Icons.account_balance_wallet_rounded, title: 'Payment Summary', subtitle: 'Transaction overview', child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _paymentMetric(context, 'Total Amount', work.amount, scheme.onSurface)),
            Container(width: 1, height: 66, color: theme.dividerColor),
            Expanded(child: _paymentMetric(context, 'Received Amount', received, scheme.primary)),
            Container(width: 1, height: 66, color: theme.dividerColor),
            Expanded(child: _paymentMetric(context, 'Pending Balance', work.balance, work.balance > 0 ? Colors.orange.shade800 : scheme.primary)),
          ]),
          const SizedBox(height: 16),
          Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: (paid ? const Color(0xFF16A36A) : Colors.orange).withOpacity(.12), borderRadius: BorderRadius.circular(30)), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(paid ? Icons.check_circle_rounded : Icons.hourglass_bottom_rounded, color: paid ? const Color(0xFF138052) : Colors.orange.shade800, size: 20), const SizedBox(width: 8), Text(paid ? 'Fully Paid' : 'Payment Pending', style: TextStyle(color: paid ? const Color(0xFF138052) : Colors.orange.shade800, fontWeight: FontWeight.w900, fontSize: 14))])),
        ])),
        if (work.wage > 0 || work.kilometers > 0 || work.otherCharges > 0) ...[
          const SizedBox(height: 14),
          _section(context, icon: Icons.receipt_long_rounded, title: 'Work Cost Breakdown', subtitle: 'Recorded charges', child: Column(children: [
            if (work.wage > 0) _costRow(context, 'Wage', work.wage),
            if (work.kilometers > 0) _costRow(context, 'TA (${work.kilometers.toStringAsFixed(0)} KM × ₹3)', work.taAmount),
            if (work.otherCharges > 0) _costRow(context, 'Other Charges', work.otherCharges),
          ])),
        ],
        const SizedBox(height: 22),
        SizedBox(height: 56, child: FilledButton.icon(onPressed: () => PdfService.exportWorkInvoice(work), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Generate Work Invoice', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)))),
      ]),
    );
  }

  Widget _section(BuildContext context, {required IconData icon, required String title, required String subtitle, required Widget child}) {
    final theme = Theme.of(context);
    return Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: theme.dividerColor), boxShadow: [BoxShadow(color: Colors.black.withOpacity(.025), blurRadius: 12, offset: const Offset(0, 4))]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Container(width: 44, height: 44, decoration: BoxDecoration(color: theme.colorScheme.primary.withOpacity(.10), shape: BoxShape.circle), child: Icon(icon, color: theme.colorScheme.primary, size: 23)), const SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)), Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))]))]),
      const SizedBox(height: 16), child,
    ]));
  }
  Widget _infoTile(BuildContext context, IconData icon, String label, String value, {bool fullWidth = false}) {
    final theme = Theme.of(context);
    return Container(width: fullWidth ? double.infinity : null, padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest.withOpacity(.35), borderRadius: BorderRadius.circular(15)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: theme.colorScheme.primary, size: 21), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)), const SizedBox(height: 4), Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w900), maxLines: 3, overflow: TextOverflow.ellipsis)]))]));
  }
  Widget _paymentMetric(BuildContext context, String label, double amount, Color color) => Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10.5)), const SizedBox(height: 7), FittedBox(fit: BoxFit.scaleDown, child: Text('₹${amount.toStringAsFixed(0)}', style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 17)))]));
  Widget _costRow(BuildContext context, String label, double value) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)), Text('₹${value.toStringAsFixed(0)}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800))]));
}
