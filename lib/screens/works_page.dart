import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../providers/catering_provider.dart';
import '../models/catering_models.dart';
import '../services/notification_service.dart';
import '../services/pdf_service.dart';
import '../theme/cp_design.dart';
import '../widgets/cp_widgets.dart';
import 'calendar_page.dart';
import 'work_details_page.dart';

class WorksPage extends StatefulWidget {
  const WorksPage({Key? key, this.openAddOnLoad = false}) : super(key: key);
  final bool openAddOnLoad;

  @override
  State<WorksPage> createState() => _WorksPageState();
}

class _WorksPageState extends State<WorksPage> {
  String selectedFilter = 'All';
  String searchQuery = '';
  DateTime? _selectedMonth; // null = all time
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _showFab = true;

  void _handleScroll() {
    final shouldShow = !_scrollController.hasClients || _scrollController.position.pixels < 24 ||
        _scrollController.position.userScrollDirection == ScrollDirection.forward;
    if (shouldShow != _showFab && mounted) setState(() => _showFab = shouldShow);
  }


  String get currentMonthText {
    const shortMonths = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final now = DateTime.now();
    return '${shortMonths[now.month - 1]} ${now.year}';
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    if (widget.openAddOnLoad) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _showAddWorkSheet(context); });
  }


  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }


  bool _inSelectedMonth(WorkItem w) => _selectedMonth == null || (w.date.year == _selectedMonth!.year && w.date.month == _selectedMonth!.month);

  Future<void> _pickMonth(CateringProvider provider) async {
    final months = provider.moneyFlowMonths;
    final picked = await showModalBottomSheet<List<DateTime?>>(
      context: context,
      builder: (sheetContext) {
        final p = CpPalette.of(sheetContext);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(sheetContext).size.height * .6),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Filter by month', style: CpText.h2(sheetContext))),
              Flexible(
                child: ListView(shrinkWrap: true, children: [
                  ListTile(
                    title: Text('All time', style: TextStyle(fontWeight: _selectedMonth == null ? FontWeight.w800 : FontWeight.w600)),
                    trailing: _selectedMonth == null ? Icon(Icons.check_circle_rounded, color: p.brand) : null,
                    onTap: () => Navigator.pop(sheetContext, <DateTime?>[null]),
                  ),
                  for (final m in months)
                    ListTile(
                      title: Text('${cpMonths[m.month - 1]} ${m.year}', style: TextStyle(fontWeight: (_selectedMonth != null && _selectedMonth!.year == m.year && _selectedMonth!.month == m.month) ? FontWeight.w800 : FontWeight.w600)),
                      trailing: (_selectedMonth != null && _selectedMonth!.year == m.year && _selectedMonth!.month == m.month) ? Icon(Icons.check_circle_rounded, color: p.brand) : null,
                      onTap: () => Navigator.pop(sheetContext, <DateTime?>[m]),
                    ),
                ]),
              ),
            ]),
          ),
        );
      },
    );
    if (picked != null && mounted) setState(() => _selectedMonth = picked.first);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CateringProvider>();
    final p = CpPalette.of(context);

    final filteredWorks = provider.works.reversed.where((item) {
      final query = searchQuery.trim().toLowerCase();
      final matchesSearch = query.isEmpty ||
          item.venue.toLowerCase().contains(query) ||
          item.location.toLowerCase().contains(query) ||
          item.eventType.toLowerCase().contains(query) ||
          item.number.toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (!_inSelectedMonth(item)) return false;
      if (selectedFilter == 'Paid') return item.isPaid;
      if (selectedFilter == 'Pending') return !item.isPaid;
      return true;
    }).toList();

    // Summary uses the existing provider calculations (all time, or the chosen month).
    final flow = provider.moneyFlowForMonth(_selectedMonth);
    final worksCount = _selectedMonth == null ? provider.totalWorksCount : provider.works.where(_inSelectedMonth).length;
    final income = _selectedMonth == null ? provider.totalIncome : flow['income']!;
    final received = _selectedMonth == null ? provider.receivedAmount : flow['received']!;
    final pending = _selectedMonth == null ? provider.pendingAmount : flow['pending']!;
    final collected = income > 0 ? (received / income).clamp(0.0, 1.0) : 0.0;
    final hasFilters = searchQuery.trim().isNotEmpty || selectedFilter != 'All' || _selectedMonth != null;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          CpPageHeader(
            title: 'Works',
            subtitle: 'Schedule & payments',
            actions: [
              CpIconButton(icon: Icons.calendar_month_rounded, tooltip: 'Open calendar', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarPage()))),
              CpIconButton(icon: Icons.tune_rounded, tooltip: 'Advanced filters', onTap: () => _showFilterSheet(context)),
            ],
          ),
          Expanded(
            child: ListView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(CpSpace.pagePad, 0, CpSpace.pagePad, 32),
              children: [
                CpSearchField(controller: _searchController, hint: 'Search venue, place or event', onChanged: (value) => setState(() => searchQuery = value)),
                const SizedBox(height: CpSpace.m),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(children: [
                    for (final filter in const ['All', 'Paid', 'Pending'])
                      Padding(padding: const EdgeInsets.only(right: 8), child: CpFilterChip(label: filter, selected: selectedFilter == filter, onTap: () => setState(() => selectedFilter = filter))),
                    CpFilterChip(
                      label: _selectedMonth == null ? 'All dates' : '${cpMonthShort(_selectedMonth!.month)} ${_selectedMonth!.year}',
                      icon: Icons.calendar_today_rounded,
                      selected: _selectedMonth != null,
                      onTap: () => _pickMonth(provider),
                    ),
                  ]),
                ),
                const SizedBox(height: CpSpace.l),
                CpCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: CpMetric(label: _selectedMonth == null ? 'Total income' : 'Income · ${cpMonthShort(_selectedMonth!.month)}', value: cpMoney(income))),
                      CpChip(label: '${(collected * 100).round()}% collected', tone: collected >= 1 ? CpTone.success : CpTone.brand, dot: false),
                    ]),
                    const SizedBox(height: CpSpace.m),
                    CpProgress(value: collected, color: p.success),
                    const SizedBox(height: CpSpace.l),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: CpMetric(label: 'Works', value: '$worksCount', icon: Icons.assignment_outlined)),
                      Expanded(child: CpMetric(label: 'Received', value: cpMoney(received), color: p.success, icon: Icons.check_circle_outline_rounded)),
                      Expanded(child: CpMetric(label: 'Pending', value: cpMoney(pending), color: pending > 0 ? p.warning : null, icon: Icons.hourglass_bottom_rounded)),
                    ]),
                  ]),
                ),
                const SizedBox(height: CpSpace.xl),
                CpSectionHeader(
                  title: 'Bookings',
                  trailing: Text('${filteredWorks.length} ${filteredWorks.length == 1 ? 'work' : 'works'}', style: CpText.caption(context)),
                ),
                const SizedBox(height: CpSpace.m),
                if (filteredWorks.isEmpty)
                  CpCard(
                    child: CpEmptyState(
                      icon: hasFilters ? Icons.search_off_rounded : Icons.event_note_outlined,
                      title: hasFilters ? 'No matching works' : 'No works yet',
                      message: hasFilters ? 'Try a different search, status or month.' : 'Tap the + button below to create your first booking.',
                      actionLabel: hasFilters ? 'Clear filters' : null,
                      onAction: hasFilters
                          ? () => setState(() {
                                searchQuery = '';
                                selectedFilter = 'All';
                                _selectedMonth = null;
                                _searchController.clear();
                              })
                          : null,
                    ),
                  )
                else
                  ...List.generate(filteredWorks.length, (i) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: CpReveal(index: i < 8 ? i : 0, child: _buildWorkCard(filteredWorks[i], context)),
                      )),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  // --- Work Card Widget ---
  Widget _buildWorkCard(WorkItem work, BuildContext context) {
    final p = CpPalette.of(context);
    final isPaid = work.isPaid;
    return CpCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WorkDetailsPage(workId: work.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CpIconBadge(icon: work.icon, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(work.venue, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.body(context).copyWith(fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -.2)),
            const SizedBox(height: 3),
            Row(children: [
              Icon(Icons.location_on_outlined, size: 13, color: p.faint),
              const SizedBox(width: 3),
              Flexible(child: Text(work.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context))),
              Text('  ·  ${work.eventType}', maxLines: 1, style: CpText.caption(context)),
            ]),
          ])),
          PopupMenuButton<String>(
            tooltip: 'Work options',
            padding: EdgeInsets.zero,
            icon: Icon(Icons.more_horiz_rounded, color: p.muted, size: 22),
            onSelected: (value) {
              if (value == 'edit') _showEditWorkSheet(context, work);
              if (value == 'pdf') PdfService.exportWorkInvoice(work);
              if (value == 'delete') _showDeleteDialog(context, work.id);
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(Icons.edit_outlined, color: p.info), title: const Text('Edit'))),
              PopupMenuItem(value: 'pdf', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(Icons.picture_as_pdf_outlined, color: p.success), title: const Text('Bill / Invoice'))),
              PopupMenuItem(value: 'delete', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(Icons.delete_outline, color: p.danger), title: const Text('Delete'))),
            ],
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(right: 10, top: 12, bottom: 12),
          child: Wrap(spacing: 14, runSpacing: 6, children: [
            _buildCardInfoItem(Icons.calendar_today_rounded, work.dateText, p.faint, p.ink),
            _buildCardInfoItem(Icons.schedule_rounded, work.reportingTime, p.faint, p.ink),
            _buildCardInfoItem(Icons.groups_2_outlined, (work.paxCount.isNotEmpty && work.paxCount != 'General') ? '${work.paxCount} pax' : 'General', p.faint, p.ink),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cpMoney(work.amount), style: CpText.amount(context, size: 19)),
              if (work.balance > 0) Padding(padding: const EdgeInsets.only(top: 2), child: Text('Balance ${cpMoney(work.balance)}', style: CpText.caption(context).copyWith(fontSize: 11.5, color: p.warning, fontWeight: FontWeight.w600))),
            ])),
            InkWell(
              borderRadius: BorderRadius.circular(CpRadius.chip),
              onTap: () => context.read<CateringProvider>().togglePaymentStatus(work.id),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: CpChip(label: work.status, tone: isPaid ? CpTone.success : CpTone.warning, icon: isPaid ? Icons.check_circle_rounded : Icons.pending_rounded),
              ),
            ),
          ]),
        ),
        if (work.note.trim().isNotEmpty) Padding(
          padding: const EdgeInsets.only(top: 10, right: 10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(10)),
            child: Text(work.note, maxLines: 2, overflow: TextOverflow.ellipsis, style: CpText.caption(context)),
          ),
        ),
      ]),
    );
  }

  Widget _buildCardInfoItem(IconData icon, String text, Color iconColor, Color textColor) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: iconColor),
      const SizedBox(width: 5),
      Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textColor)),
    ]);
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        final p = CpPalette.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Filter works', style: CpText.h2(ctx)),
              const SizedBox(height: 4),
              Text('Show bookings by payment status', style: CpText.caption(ctx)),
              const SizedBox(height: 10),
              for (final value in const ['All', 'Paid', 'Pending'])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(value, style: TextStyle(fontWeight: selectedFilter == value ? FontWeight.w800 : FontWeight.w600)),
                  trailing: selectedFilter == value ? Icon(Icons.check_circle_rounded, color: p.brand) : null,
                  onTap: () {
                    setState(() => selectedFilter = value);
                    Navigator.pop(ctx);
                  },
                ),
            ]),
          ),
        );
      },
    );
  }

  // --- ADD WORK BOTTOM SHEET ---
  void _showAddWorkSheet(BuildContext context) {
    final venueController = TextEditingController();
    final locationController = TextEditingController();
    final amountController = TextEditingController();
    final advanceController = TextEditingController();
    final paxController = TextEditingController();
    final noteController = TextEditingController();

    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = const TimeOfDay(hour: 7, minute: 0);
    String selectedEventType = 'Wedding';

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 10,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Book Catering Work',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: scheme.onSurface),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                _buildModernTextField(
                  controller: venueController,
                  label: 'Venue / Auditorium Name *',
                  hint: 'eg: Grand Royal Auditorium',
                  icon: Icons.storefront_outlined,
                  isDark: isDark,
                  scheme: scheme,
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _buildModernTextField(
                        controller: locationController,
                        label: 'Place / Location *',
                        hint: 'eg: Kochi',
                        icon: Icons.location_on_outlined,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedEventType,
                        dropdownColor: theme.cardColor,
                        decoration: _buildInputDecoration('Event Type', isDark, scheme),
                        items: ['Wedding', 'Reception', 'Birthday', 'Corporate', 'Other'].map((type) {
                          return DropdownMenuItem(value: type, child: Text(type, style: const TextStyle(fontSize: 13)));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setModalState(() => selectedEventType = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2025),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setModalState(() => selectedDate = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            color: CpPalette.of(context).surfaceAlt,
                            border: Border.all(color: scheme.outline.withOpacity(0.35)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Event Date', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(Icons.calendar_today_outlined, size: 14, color: scheme.primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: scheme.onSurface),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: selectedTime,
                          );
                          if (picked != null) {
                            setModalState(() => selectedTime = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            color: CpPalette.of(context).surfaceAlt,
                            border: Border.all(color: scheme.outline.withOpacity(0.35)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Reporting Time', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(Icons.schedule_rounded, size: 14, color: scheme.primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    selectedTime.format(context),
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: scheme.onSurface),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _buildModernTextField(
                        controller: amountController,
                        label: 'Total Amount (₹) *',
                        hint: '0',
                        keyboardType: TextInputType.number,
                        icon: Icons.currency_rupee_rounded,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildModernTextField(
                        controller: advanceController,
                        label: 'Advance (₹)',
                        hint: '0',
                        keyboardType: TextInputType.number,
                        icon: Icons.payments_outlined,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _buildModernTextField(
                        controller: paxController,
                        label: 'Plates / Pax Count',
                        hint: 'eg: 800 Pax',
                        icon: Icons.people_outline_rounded,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildModernTextField(
                        controller: noteController,
                        label: 'Phone / Note',
                        hint: 'eg: 9876543210',
                        icon: Icons.notes_rounded,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      if (venueController.text.trim().isEmpty) return;

                      final total = double.tryParse(amountController.text) ?? 0.0;
                      final received = double.tryParse(advanceController.text) ?? 0.0;
                      final balance = (total - received).clamp(0.0, double.infinity);
                      final isPaid = received >= total && total > 0;

                      final newWork = WorkItem(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        number: '${context.read<CateringProvider>().works.length + 1}'.padLeft(2, '0'),
                        venue: venueController.text.trim(),
                        location: locationController.text.trim().isEmpty ? 'General' : locationController.text.trim(),
                        date: selectedDate,
                        reportingTime: selectedTime.format(context),
                        eventType: selectedEventType,
                        paxCount: paxController.text.trim().isEmpty ? 'General' : paxController.text.trim(),
                        note: noteController.text.trim(),
                        amount: total,
                        balance: balance,
                        isPaid: isPaid,
                        status: isPaid ? 'Paid' : 'Pending',
                      );

                      context.read<CateringProvider>().addWork(newWork);
                      NotificationService.scheduleWorkReminder(newWork);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save Catering Work', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- EDIT WORK BOTTOM SHEET ---
  void _showEditWorkSheet(BuildContext context, WorkItem work) {
    final venueController = TextEditingController(text: work.venue);
    final locationController = TextEditingController(text: work.location);
    final amountController = TextEditingController(text: work.amount.toStringAsFixed(0));
    final advanceController = TextEditingController(text: (work.amount - work.balance).toStringAsFixed(0));
    final paxController = TextEditingController(text: work.paxCount);
    final noteController = TextEditingController(text: work.note);

    DateTime selectedDate = work.date;
    String reportingTime = work.reportingTime;
    String selectedEventType = work.eventType;

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 10,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Edit Catering Work',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: scheme.onSurface),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                _buildModernTextField(
                  controller: venueController,
                  label: 'Venue Name',
                  icon: Icons.storefront_outlined,
                  isDark: isDark,
                  scheme: scheme,
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _buildModernTextField(
                        controller: locationController,
                        label: 'Location',
                        icon: Icons.location_on_outlined,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: ['Wedding', 'Reception', 'Birthday', 'Corporate', 'Other'].contains(selectedEventType)
                            ? selectedEventType
                            : 'Other',
                        dropdownColor: theme.cardColor,
                        decoration: _buildInputDecoration('Event Type', isDark, scheme),
                        items: ['Wedding', 'Reception', 'Birthday', 'Corporate', 'Other'].map((type) {
                          return DropdownMenuItem(value: type, child: Text(type, style: const TextStyle(fontSize: 13)));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setModalState(() => selectedEventType = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2025),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setModalState(() => selectedDate = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            color: CpPalette.of(context).surfaceAlt,
                            border: Border.all(color: scheme.outline.withOpacity(0.35)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Event Date', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                              const SizedBox(height: 3),
                              Text(
                                '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: scheme.onSurface),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: const TimeOfDay(hour: 7, minute: 0),
                          );
                          if (picked != null) {
                            setModalState(() => reportingTime = picked.format(context));
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            color: CpPalette.of(context).surfaceAlt,
                            border: Border.all(color: scheme.outline.withOpacity(0.35)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Reporting Time', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                              const SizedBox(height: 3),
                              Text(
                                reportingTime,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: scheme.onSurface),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _buildModernTextField(
                        controller: amountController,
                        label: 'Total (₹)',
                        keyboardType: TextInputType.number,
                        icon: Icons.currency_rupee_rounded,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildModernTextField(
                        controller: advanceController,
                        label: 'Received (₹)',
                        keyboardType: TextInputType.number,
                        icon: Icons.payments_outlined,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _buildModernTextField(
                        controller: paxController,
                        label: 'Pax / Plates',
                        icon: Icons.people_outline_rounded,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildModernTextField(
                        controller: noteController,
                        label: 'Phone / Note',
                        icon: Icons.notes_rounded,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      final total = double.tryParse(amountController.text) ?? work.amount;
                      final received = double.tryParse(advanceController.text) ?? (work.amount - work.balance);
                      final isPaid = received >= total;

                      final updated = work.copyWith(
                        venue: venueController.text,
                        location: locationController.text,
                        date: selectedDate,
                        reportingTime: reportingTime,
                        eventType: selectedEventType,
                        paxCount: paxController.text,
                        note: noteController.text,
                        amount: total,
                        balance: (total - received).clamp(0, double.infinity),
                        isPaid: isPaid,
                        status: isPaid ? 'Paid' : 'Pending',
                      );

                      context.read<CateringProvider>().updateWork(updated);
                      NotificationService.scheduleWorkReminder(updated);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Helper Methods & Delete Dialog ---
  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    TextInputType? keyboardType,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(fontSize: 13.5, color: scheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 12, color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280)),
        hintText: hint,
        hintStyle: TextStyle(fontSize: 12, color: isDark ? Colors.grey[600] : Colors.grey[400]),
        prefixIcon: icon != null ? Icon(icon, size: 18, color: scheme.primary) : null,
        filled: true,
        fillColor: CpPalette.of(context).surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outline.withOpacity(0.35)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outline.withOpacity(0.35)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String label, bool isDark, ColorScheme scheme) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(fontSize: 12, color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280)),
      filled: true,
      fillColor: CpPalette.of(context).surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outline.withOpacity(0.35)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outline.withOpacity(0.35)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, String workId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Work?'),
        content: const Text('Are you sure you want to remove this catering record?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              context.read<CateringProvider>().deleteWork(workId);
              NotificationService.cancelWorkReminder(workId);
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
