import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../providers/catering_provider.dart';
import '../models/catering_models.dart';
import '../theme/cp_design.dart';
import '../widgets/cp_widgets.dart';
import 'calendar_page.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({Key? key, this.openAddOnLoad = false}) : super(key: key);
  final bool openAddOnLoad;

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  String selectedFilter = 'All';
  String searchQuery = '';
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
    if (widget.openAddOnLoad) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _showAddExpenseSheet(context); });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();

    super.dispose();
  }

  Color _categoryColor(CpPalette p, String category) {
    switch (category.toLowerCase()) {
      case 'travel': return p.info;
      case 'food': return p.warning;
      case 'uniform': return p.brand;
      default: return p.muted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CateringProvider>();
    final p = CpPalette.of(context);

    // Dynamic categories list
    final Set<String> categoriesSet = {'All', 'Travel', 'Food', 'Uniform', 'Other'};
    for (var exp in provider.expenses) {
      if (exp.category.trim().isNotEmpty) {
        categoriesSet.add(exp.category.trim());
      }
    }
    final allCategoryFilters = categoriesSet.toList();

    // Filtered expenses list
    final filteredExpenses = provider.expenses.reversed.where((item) {
      final matchesSearch = item.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
          item.subNote.toLowerCase().contains(searchQuery.toLowerCase());
      if (!matchesSearch) return false;
      if (selectedFilter.toLowerCase() == 'all') return true;
      return item.category.toLowerCase() == selectedFilter.toLowerCase();
    }).toList();

    final total = provider.totalExpenses;
    final byCategory = provider.expenseByCategory;
    final hasFilters = searchQuery.trim().isNotEmpty || selectedFilter != 'All';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          CpPageHeader(
            title: 'Expenses',
            subtitle: 'Track spending and categories',
            actions: [
              CpIconButton(icon: Icons.calendar_month_rounded, tooltip: 'Open calendar', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarPage()))),
            ],
          ),
          Expanded(
            child: ListView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(CpSpace.pagePad, 0, CpSpace.pagePad, 32),
              children: [
                CpReveal(
                  child: CpCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Total expenses', style: CpText.caption(context)),
                          const SizedBox(height: 6),
                          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: CpAnimatedAmount(value: total, style: CpText.amount(context, size: 30, color: p.ink))),
                        ])),
                        CpChip(label: '${provider.expenses.length} ${provider.expenses.length == 1 ? 'record' : 'records'}', tone: CpTone.neutral, dot: false),
                      ]),
                      if (total > 0) ...[
                        const SizedBox(height: CpSpace.l),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            height: 8,
                            child: Row(children: [
                              for (final e in byCategory.entries)
                                if (e.value > 0) Expanded(flex: (e.value / total * 1000).round().clamp(1, 1000).toInt(), child: Container(color: _categoryColor(p, e.key))),
                            ]),
                          ),
                        ),
                        const SizedBox(height: CpSpace.m),
                        for (final e in byCategory.entries)
                          if (e.value > 0) Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(children: [
                              Container(width: 8, height: 8, decoration: BoxDecoration(color: _categoryColor(p, e.key), borderRadius: BorderRadius.circular(3))),
                              const SizedBox(width: 10),
                              Expanded(child: Text(e.key, style: CpText.body(context))),
                              Text(cpMoney(e.value), style: CpText.amount(context, size: 14)),
                              SizedBox(width: 44, child: Text('${(e.value / total * 100).round()}%', textAlign: TextAlign.end, style: CpText.caption(context))),
                            ]),
                          ),
                      ],
                    ]),
                  ),
                ),
                const SizedBox(height: CpSpace.m),
                Row(children: [
                  Expanded(child: CpCard(padding: const EdgeInsets.all(14), child: CpMetric(label: 'Travel trips', value: '${provider.travelCount}', icon: Icons.directions_bus_outlined, color: p.info))),
                  const SizedBox(width: CpSpace.m),
                  Expanded(child: CpCard(padding: const EdgeInsets.all(14), child: CpMetric(label: 'Food entries', value: '${provider.foodCount}', icon: Icons.restaurant_outlined, color: p.warning))),
                ]),
                const SizedBox(height: CpSpace.xl),
                CpSearchField(controller: _searchController, hint: 'Search expenses', onChanged: (value) => setState(() => searchQuery = value)),
                const SizedBox(height: CpSpace.m),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(children: [
                    for (final category in allCategoryFilters)
                      Padding(padding: const EdgeInsets.only(right: 8), child: CpFilterChip(label: category, selected: selectedFilter == category, onTap: () => setState(() => selectedFilter = category))),
                  ]),
                ),
                const SizedBox(height: CpSpace.xl),
                CpSectionHeader(
                  title: 'History',
                  trailing: Text('${filteredExpenses.length} ${filteredExpenses.length == 1 ? 'record' : 'records'}', style: CpText.caption(context)),
                ),
                const SizedBox(height: CpSpace.m),
                if (filteredExpenses.isEmpty)
                  CpCard(
                    child: CpEmptyState(
                      icon: hasFilters ? Icons.search_off_rounded : Icons.receipt_long_outlined,
                      title: hasFilters ? 'No matching expenses' : 'No expenses yet',
                      message: hasFilters ? 'Try another keyword or category.' : 'Tap the + button below to add your first expense.',
                    ),
                  )
                else
                  ...List.generate(filteredExpenses.length, (i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: CpReveal(index: i < 8 ? i : 0, child: _buildExpenseCard(filteredExpenses[i], context)),
                      )),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildExpenseCard(ExpenseItem expense, BuildContext context) {
    final p = CpPalette.of(context);
    final color = _categoryColor(p, expense.category);
    return CpCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Row(children: [
        CpIconBadge(icon: expense.icon, color: color, size: 42),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(expense.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.body(context).copyWith(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -.2)),
          const SizedBox(height: 3),
          Text(expense.subNote.trim().isEmpty ? expense.dateText : '${expense.dateText}  ·  ${expense.subNote}', maxLines: 1, overflow: TextOverflow.ellipsis, style: CpText.caption(context)),
          const SizedBox(height: 6),
          CpChip(label: expense.category, tone: CpTone.neutral),
        ])),
        const SizedBox(width: 8),
        Text(cpMoney(expense.amount), style: CpText.amount(context, size: 16)),
        PopupMenuButton<String>(
          tooltip: 'Options',
          padding: EdgeInsets.zero,
          icon: Icon(Icons.more_vert_rounded, color: p.muted, size: 20),
          onSelected: (val) {
            if (val == 'edit') {
              _showEditExpenseSheet(context, expense);
            } else if (val == 'delete') {
              _showDeleteDialog(context, expense.id);
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(value: 'edit', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(Icons.edit_outlined, color: p.info), title: const Text('Edit'))),
            PopupMenuItem(value: 'delete', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(Icons.delete_outline, color: p.danger), title: Text('Delete', style: TextStyle(color: p.danger)))),
          ],
        ),
      ]),
    );
  }

  // --- ADD EXPENSE BOTTOM SHEET ---
  void _showAddExpenseSheet(BuildContext context) {
    final titleController = TextEditingController();
    final noteController = TextEditingController();
    final amountController = TextEditingController();
    final customCatController = TextEditingController();

    DateTime selectedExpenseDate = DateTime.now();
    String selectedCat = 'Travel';
    bool isCustom = false;

    final standardCategories = [
      'Travel',
      'Food',
      'Uniform',
      'Provisions / Grocery',
      'Gas & Fuel',
      'Staff Wage',
      'Other / Custom'
    ];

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
                      'Add New Expense',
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
                  controller: titleController,
                  label: 'Expense Description *',
                  hint: 'eg: Chicken 20kg',
                  icon: Icons.edit_note_rounded,
                  isDark: isDark,
                  scheme: scheme,
                ),
                const SizedBox(height: 10),

                // Manual Date Picker Box
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedExpenseDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setModalState(() => selectedExpenseDate = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: CpPalette.of(context).surfaceAlt,
                      border: Border.all(color: scheme.outline.withOpacity(0.35)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_today_rounded, size: 16, color: scheme.primary),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Expense Date', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                                Text(
                                  '${selectedExpenseDate.day}/${selectedExpenseDate.month}/${selectedExpenseDate.year}',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: scheme.onSurface),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Icon(Icons.keyboard_arrow_down_rounded, color: scheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                _buildModernTextField(
                  controller: amountController,
                  label: 'Amount (₹) *',
                  hint: '0',
                  keyboardType: TextInputType.number,
                  icon: Icons.currency_rupee_rounded,
                  isDark: isDark,
                  scheme: scheme,
                ),
                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  value: selectedCat,
                  dropdownColor: theme.cardColor,
                  decoration: _buildInputDecoration('Category', isDark, scheme),
                  items: standardCategories.map((cat) {
                    return DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(fontSize: 13)));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() {
                        selectedCat = val;
                        isCustom = (val == 'Other / Custom');
                      });
                    }
                  },
                ),

                if (isCustom) ...[
                  const SizedBox(height: 10),
                  _buildModernTextField(
                    controller: customCatController,
                    label: 'Enter Custom Category Name *',
                    hint: 'eg: Ice block, Plastic items etc.',
                    icon: Icons.label_outline_rounded,
                    isDark: isDark,
                    scheme: scheme,
                  ),
                ],
                const SizedBox(height: 10),

                _buildModernTextField(
                  controller: noteController,
                  label: 'Sub Note / Shop Name',
                  hint: 'eg: Daily bazaar Kochi',
                  icon: Icons.storefront_outlined,
                  isDark: isDark,
                  scheme: scheme,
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
                      if (titleController.text.trim().isEmpty) return;

                      final amount = double.tryParse(amountController.text) ?? 0.0;
                      final finalCat = (isCustom && customCatController.text.trim().isNotEmpty)
                          ? customCatController.text.trim()
                          : (isCustom ? 'Other' : selectedCat);

                      final newExpense = ExpenseItem(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        number: '${context.read<CateringProvider>().expenses.length + 1}'.padLeft(2, '0'),
                        title: titleController.text.trim(),
                        subNote: noteController.text.trim().isEmpty ? 'General' : noteController.text.trim(),
                        category: finalCat,
                        date: selectedExpenseDate,
                        amount: amount,
                      );

                      context.read<CateringProvider>().addExpense(newExpense);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save Expense', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- EDIT EXPENSE BOTTOM SHEET ---
  void _showEditExpenseSheet(BuildContext context, ExpenseItem expense) {
    final titleController = TextEditingController(text: expense.title);
    final amountController = TextEditingController(text: expense.amount.toStringAsFixed(0));
    final noteController = TextEditingController(text: expense.subNote);
    final customCatController = TextEditingController();

    DateTime selectedExpenseDate = expense.date;
    final standardCategories = [
      'Travel',
      'Food',
      'Uniform',
      'Provisions / Grocery',
      'Gas & Fuel',
      'Staff Wage',
      'Other / Custom'
    ];

    bool isCustom = !['Travel', 'Food', 'Uniform', 'Provisions / Grocery', 'Gas & Fuel', 'Staff Wage'].contains(expense.category);
    String selectedCat = isCustom ? 'Other / Custom' : expense.category;
    if (isCustom) {
      customCatController.text = expense.category;
    }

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
                      'Edit Expense',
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
                  controller: titleController,
                  label: 'Expense Title',
                  icon: Icons.edit_note_rounded,
                  isDark: isDark,
                  scheme: scheme,
                ),
                const SizedBox(height: 10),

                // Manual Date Selection
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedExpenseDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setModalState(() => selectedExpenseDate = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: CpPalette.of(context).surfaceAlt,
                      border: Border.all(color: scheme.outline.withOpacity(0.35)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_today_rounded, size: 16, color: scheme.primary),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Expense Date', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                                Text(
                                  '${selectedExpenseDate.day}/${selectedExpenseDate.month}/${selectedExpenseDate.year}',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: scheme.onSurface),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Icon(Icons.keyboard_arrow_down_rounded, color: scheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                _buildModernTextField(
                  controller: amountController,
                  label: 'Amount (₹)',
                  keyboardType: TextInputType.number,
                  icon: Icons.currency_rupee_rounded,
                  isDark: isDark,
                  scheme: scheme,
                ),
                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  value: selectedCat,
                  dropdownColor: theme.cardColor,
                  decoration: _buildInputDecoration('Category', isDark, scheme),
                  items: standardCategories.map((cat) {
                    return DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(fontSize: 13)));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() {
                        selectedCat = val;
                        isCustom = (val == 'Other / Custom');
                      });
                    }
                  },
                ),

                if (isCustom) ...[
                  const SizedBox(height: 10),
                  _buildModernTextField(
                    controller: customCatController,
                    label: 'Custom Category Name',
                    icon: Icons.label_outline_rounded,
                    isDark: isDark,
                    scheme: scheme,
                  ),
                ],
                const SizedBox(height: 10),

                _buildModernTextField(
                  controller: noteController,
                  label: 'Note / Location',
                  icon: Icons.storefront_outlined,
                  isDark: isDark,
                  scheme: scheme,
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
                      final amount = double.tryParse(amountController.text) ?? expense.amount;
                      final finalCat = (isCustom && customCatController.text.trim().isNotEmpty)
                          ? customCatController.text.trim()
                          : (isCustom ? 'Other' : selectedCat);

                      final updated = expense.copyWith(
                        title: titleController.text,
                        subNote: noteController.text,
                        amount: amount,
                        category: finalCat,
                        date: selectedExpenseDate,
                      );

                      context.read<CateringProvider>().updateExpense(updated);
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

  // --- Helper Widgets for Form Inputs ---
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

  // --- DELETE CONFIRMATION DIALOG ---
  void _showDeleteDialog(BuildContext context, String expenseId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Expense?'),
        content: const Text('Are you sure you want to remove this expense record?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              context.read<CateringProvider>().deleteExpense(expenseId);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Expense record deleted!')),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
