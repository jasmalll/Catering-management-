import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:provider/provider.dart';
import '../providers/catering_provider.dart';
import '../models/catering_models.dart';
import '../theme/cp_design.dart';
import '../widgets/cp_widgets.dart';
import 'work_details_page.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({Key? key}) : super(key: key);

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    if (isSameDay(d, now)) return 'Today';
    if (isSameDay(d, now.add(const Duration(days: 1)))) return 'Tomorrow';
    return '${d.day} ${cpMonths[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CateringProvider>();
    final p = CpPalette.of(context);
    final selectedWorks = provider.works.where((work) => isSameDay(work.date, _selectedDay)).toList();
    final monthWorks = provider.works.where((w) => w.date.year == _focusedDay.year && w.date.month == _focusedDay.month).toList();
    final monthPending = monthWorks.where((w) => !w.isPaid).length;
    final today = DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);
    final upcoming = provider.works
        .where((w) => !w.date.isBefore(startOfToday) && !isSameDay(w.date, _selectedDay))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final upcomingShown = upcoming.take(3).toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Calendar'),
          Text('Plan your catering schedule', style: CpText.caption(context).copyWith(fontSize: 12)),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton(
              onPressed: () => setState(() { _focusedDay = DateTime.now(); _selectedDay = _focusedDay; }),
              child: const Text('Today'),
            ),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(CpSpace.pagePad, CpSpace.s, CpSpace.pagePad, 32),
        children: [
          CpCard(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: TableCalendar<WorkItem>(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              calendarFormat: CalendarFormat.month,
              availableCalendarFormats: const {CalendarFormat.month: 'Month'},
              startingDayOfWeek: StartingDayOfWeek.monday,
              rowHeight: 48,
              daysOfWeekHeight: 28,
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -.2),
                leftChevronIcon: Icon(Icons.chevron_left_rounded, color: p.ink),
                rightChevronIcon: Icon(Icons.chevron_right_rounded, color: p.ink),
              ),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: TextStyle(color: p.faint, fontSize: 11, fontWeight: FontWeight.w700),
                weekendStyle: TextStyle(color: p.faint, fontSize: 11, fontWeight: FontWeight.w700),
              ),
              calendarStyle: CalendarStyle(
                outsideDaysVisible: false,
                defaultTextStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
                weekendTextStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
                todayDecoration: BoxDecoration(color: p.brandSoft, shape: BoxShape.circle),
                todayTextStyle: TextStyle(color: p.brand, fontWeight: FontWeight.w800),
                selectedDecoration: BoxDecoration(color: p.brand, shape: BoxShape.circle),
                selectedTextStyle: TextStyle(color: p.onBrand, fontWeight: FontWeight.w800),
                markersMaxCount: 1,
              ),
              calendarBuilders: CalendarBuilders<WorkItem>(
                markerBuilder: (context, day, events) {
                  if (events.isEmpty) return const SizedBox.shrink();
                  final allPaid = events.every((e) => e.isPaid);
                  return Positioned(
                    bottom: 5,
                    child: Container(width: 6, height: 6, decoration: BoxDecoration(color: allPaid ? p.success : p.warning, shape: BoxShape.circle)),
                  );
                },
              ),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onPageChanged: (focusedDay) => setState(() => _focusedDay = focusedDay),
              eventLoader: (day) => provider.works.where((w) => isSameDay(w.date, day)).toList(),
            ),
          ),
          const SizedBox(height: CpSpace.m),
          Row(children: [
            Expanded(child: CpCard(padding: const EdgeInsets.all(14), child: CpMetric(label: '${cpMonthShort(_focusedDay.month)} events', value: '${monthWorks.length}', icon: Icons.event_outlined))),
            const SizedBox(width: CpSpace.m),
            Expanded(child: CpCard(padding: const EdgeInsets.all(14), child: CpMetric(label: 'Payment pending', value: '$monthPending', icon: Icons.hourglass_bottom_rounded, color: monthPending > 0 ? p.warning : null))),
          ]),
          const SizedBox(height: CpSpace.m),
          Row(children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: p.success, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text('Paid', style: CpText.caption(context)),
            const SizedBox(width: 16),
            Container(width: 8, height: 8, decoration: BoxDecoration(color: p.warning, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text('Pending', style: CpText.caption(context)),
          ]),
          const SizedBox(height: CpSpace.xl),
          CpSectionHeader(
            title: _selectedDay == null ? 'Events' : _dayLabel(_selectedDay!),
            subtitle: _selectedDay == null ? null : '${cpMonths[_selectedDay!.month - 1]} ${_selectedDay!.day}, ${_selectedDay!.year}',
            trailing: CpChip(label: '${selectedWorks.length} scheduled', tone: selectedWorks.isEmpty ? CpTone.neutral : CpTone.brand, dot: false),
          ),
          const SizedBox(height: CpSpace.m),
          if (selectedWorks.isEmpty)
            CpCard(child: CpEmptyState(icon: Icons.event_busy_outlined, title: 'Nothing scheduled', message: 'No catering works on this date. Choose another day to see its events.'))
          else
            ...selectedWorks.map((w) => Padding(padding: const EdgeInsets.only(bottom: 10), child: _EventTile(work: w))),
          if (upcomingShown.isNotEmpty) ...[
            const SizedBox(height: CpSpace.xl),
            const CpSectionHeader(title: 'Upcoming works', subtitle: 'Next on your schedule'),
            const SizedBox(height: CpSpace.m),
            ...upcomingShown.map((w) => Padding(padding: const EdgeInsets.only(bottom: 10), child: _EventTile(work: w, showDate: true))),
          ],
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.work, this.showDate = false});
  final WorkItem work;
  final bool showDate;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return CpCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WorkDetailsPage(workId: work.id))),
      child: Row(children: [
        CpIconBadge(icon: work.icon, color: work.isPaid ? p.success : p.warning, size: 44),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(work.venue, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.body(context).copyWith(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 3),
          Text(showDate ? '${work.dateText}  ·  ${work.reportingTime}' : '${work.location}  ·  ${work.reportingTime}', maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context)),
        ])),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(cpMoney(work.amount), style: CpText.amount(context, size: 15)),
          const SizedBox(height: 6),
          CpChip(label: work.status, tone: work.isPaid ? CpTone.success : CpTone.warning),
        ]),
      ]),
    );
  }
}
