import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/catering_models.dart';
import '../providers/catering_provider.dart';
import '../services/pdf_service.dart';
import '../theme/cp_design.dart';
import '../widgets/cp_widgets.dart';

class WorkDetailsPage extends StatelessWidget {
  const WorkDetailsPage({super.key, required this.workId});
  final String workId;

  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    final provider = context.watch<CateringProvider>();
    final matches = provider.works.where((w) => w.id == workId);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Work details')),
        body: const CpEmptyState(icon: Icons.event_busy_outlined, title: 'Work not found', message: 'This work is no longer available.'),
      );
    }
    final WorkItem work = matches.first;
    final received = work.amount - work.balance;
    final paid = work.balance <= 0;
    final progress = work.amount > 0 ? received / work.amount : 0.0;
    final statusColor = paid ? p.success : p.warning;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Work details'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CpIconButton(icon: Icons.picture_as_pdf_outlined, tooltip: 'Export PDF', onTap: () => PdfService.exportWorkInvoice(work)),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(CpSpace.pagePad, CpSpace.s, CpSpace.pagePad, 32),
        children: [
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
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(CpRadius.chip)),
                    child: Text('WORK #${work.number}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: .8)),
                  ),
                  const Spacer(),
                  Icon(work.icon, color: Colors.white.withOpacity(.7), size: 20),
                  const SizedBox(width: 6),
                  Text(work.eventType, style: TextStyle(color: Colors.white.withOpacity(.8), fontSize: 12, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 16),
                Text(work.venue, style: const TextStyle(color: Colors.white, fontSize: 24, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -.6)),
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.location_on_outlined, color: Colors.white.withOpacity(.75), size: 17),
                  const SizedBox(width: 5),
                  Expanded(child: Text(work.location, style: TextStyle(color: Colors.white.withOpacity(.8), fontSize: 14, fontWeight: FontWeight.w500))),
                ]),
                const SizedBox(height: 18),
                Container(height: 1, color: Colors.white.withOpacity(.12)),
                const SizedBox(height: 14),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Total amount', style: TextStyle(color: Colors.white.withOpacity(.6), fontSize: 11)),
                    const SizedBox(height: 3),
                    Text(cpMoney(work.amount), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.8)),
                  ]),
                  const Spacer(),
                  CpChip(label: paid ? 'Paid' : 'Pending', tone: paid ? CpTone.success : CpTone.warning),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: CpSpace.xl),
          CpReveal(
            index: 1,
            child: _Section(
              title: 'Event information',
              child: Column(children: [
                Row(children: [
                  Expanded(child: _InfoTile(icon: Icons.calendar_month_outlined, label: 'Work date', value: work.dateText)),
                  const SizedBox(width: 10),
                  Expanded(child: _InfoTile(icon: Icons.celebration_outlined, label: 'Event type', value: work.eventType)),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _InfoTile(icon: Icons.access_time_rounded, label: 'Reporting time', value: work.reportingTime)),
                  const SizedBox(width: 10),
                  Expanded(child: _InfoTile(icon: Icons.groups_outlined, label: 'Plates / general', value: work.paxCount)),
                ]),
                if (work.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _InfoTile(icon: Icons.notes_rounded, label: 'Notes', value: work.note, fullWidth: true),
                ],
              ]),
            ),
          ),
          const SizedBox(height: CpSpace.m),
          CpReveal(
            index: 2,
            child: _Section(
              title: 'Payment summary',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: CpMetric(label: 'Total', value: cpMoney(work.amount))),
                  Expanded(child: CpMetric(label: 'Received', value: cpMoney(received), color: p.success)),
                  Expanded(child: CpMetric(label: 'Pending', value: cpMoney(work.balance), color: work.balance > 0 ? p.warning : p.success)),
                ]),
                const SizedBox(height: CpSpace.l),
                CpProgress(value: progress, color: statusColor, height: 8),
                const SizedBox(height: CpSpace.m),
                Row(children: [
                  Icon(paid ? Icons.check_circle_rounded : Icons.hourglass_bottom_rounded, color: statusColor, size: 18),
                  const SizedBox(width: 8),
                  Text(paid ? 'Fully paid' : 'Payment pending', style: TextStyle(color: statusColor, fontWeight: FontWeight.w700, fontSize: 13)),
                  const Spacer(),
                  Text('${(progress.clamp(0.0, 1.0) * 100).round()}% received', style: CpText.caption(context)),
                ]),
              ]),
            ),
          ),
          if (work.wage > 0 || work.kilometers > 0 || work.otherCharges > 0) ...[
            const SizedBox(height: CpSpace.m),
            CpReveal(
              index: 3,
              child: _Section(
                title: 'Work cost breakdown',
                child: Column(children: [
                  if (work.wage > 0) _CostRow(label: 'Wage', value: work.wage),
                  if (work.kilometers > 0) _CostRow(label: 'TA (${work.kilometers.toStringAsFixed(0)} KM × ₹3)', value: work.taAmount),
                  if (work.otherCharges > 0) _CostRow(label: 'Other charges', value: work.otherCharges),
                ]),
              ),
            ),
          ],
          const SizedBox(height: CpSpace.xl),
          FilledButton.icon(
            onPressed: () => PdfService.exportWorkInvoice(work),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Generate work invoice'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => CpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: CpText.h2(context)),
          const SizedBox(height: CpSpace.l),
          child,
        ]),
      );
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.label, required this.value, this.fullWidth = false});
  final IconData icon;
  final String label, value;
  final bool fullWidth;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(CpRadius.field)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: p.brand, size: 19),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: CpText.caption(context).copyWith(fontSize: 11)),
          const SizedBox(height: 3),
          Text(value, maxLines: 3, overflow: TextOverflow.ellipsis, style: CpText.body(context).copyWith(fontWeight: FontWeight.w700)),
        ])),
      ]),
    );
  }
}

class _CostRow extends StatelessWidget {
  const _CostRow({required this.label, required this.value});
  final String label;
  final double value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Expanded(child: Text(label, style: CpText.body(context).copyWith(color: CpPalette.of(context).muted))),
          Text(cpMoney(value), style: CpText.amount(context, size: 15)),
        ]),
      );
}
