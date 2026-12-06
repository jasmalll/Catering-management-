import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/catering_models.dart';
import '../providers/catering_provider.dart';
import '../services/notification_service.dart';
import 'expenses_page.dart';

class AddEntryPage extends StatefulWidget {
  const AddEntryPage({super.key});
  @override
  State<AddEntryPage> createState() => _AddEntryPageState();
}

class _AddEntryPageState extends State<AddEntryPage> {
  bool _isWork = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Scaffold(
      appBar: AppBar(title: const Text('Add New Entry')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Text('What would you like to add?', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -.6)),
            const SizedBox(height: 6),
            Text('Choose a section to continue', style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 26),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(40), border: Border.all(color: theme.dividerColor), boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 16, offset: const Offset(0, 5))]),
              child: Row(children: [
                Expanded(child: _tab('Work', Icons.business_center_rounded, true, primary, theme)),
                Expanded(child: _tab('Expense', Icons.account_balance_wallet_outlined, false, primary, theme)),
              ]),
            ),
            const SizedBox(height: 22),
            const _WorkEntryForm(),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, IconData icon, bool workTab, Color primary, ThemeData theme) {
    final selected = _isWork == workTab;
    return InkWell(
      borderRadius: BorderRadius.circular(36),
      onTap: () {
        if (workTab) {
          setState(() => _isWork = true);
        } else {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesPage(openAddOnLoad: true)));
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(color: selected ? primary : Colors.transparent, borderRadius: BorderRadius.circular(36)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 21, color: selected ? Colors.white : theme.colorScheme.onSurface), const SizedBox(width: 9), Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: selected ? Colors.white : theme.colorScheme.onSurface))]),
      ),
    );
  }
}

class _WorkEntryForm extends StatefulWidget {
  const _WorkEntryForm();
  @override
  State<_WorkEntryForm> createState() => _WorkEntryFormState();
}

class _WorkEntryFormState extends State<_WorkEntryForm> {
  final _venue = TextEditingController();
  final _location = TextEditingController();
  final _wage = TextEditingController();
  final _km = TextEditingController();
  final _plates = TextEditingController();
  final _charges = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  TimeOfDay _time = const TimeOfDay(hour: 7, minute: 0);
  String _eventType = 'Wedding';
  bool _saving = false;

  double get _wageValue => double.tryParse(_wage.text.trim()) ?? 0;
  double get _kmValue => double.tryParse(_km.text.trim()) ?? 0;
  double get _ta => _kmValue * 3;
  double get _chargesValue => double.tryParse(_charges.text.trim()) ?? 0;
  double get _total => _wageValue + _ta + _chargesValue;

  @override
  void initState() {
    super.initState();
    for (final c in [_wage, _km, _charges]) { c.addListener(_refresh); }
  }
  void _refresh() { if (mounted) setState(() {}); }
  @override
  void dispose() { for (final c in [_venue, _location, _wage, _km, _plates, _charges, _note]) { c.dispose(); } super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(28), border: Border.all(color: theme.dividerColor), boxShadow: [BoxShadow(color: Colors.black.withOpacity(.035), blurRadius: 18, offset: const Offset(0, 6))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [Container(width: 58, height: 58, decoration: BoxDecoration(color: scheme.primary.withOpacity(.10), shape: BoxShape.circle), child: Icon(Icons.business_center_rounded, color: scheme.primary, size: 29)), const SizedBox(width: 13), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Work', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)), Text('Create a new catering booking', style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant))]))]),
        const SizedBox(height: 20),
        _field(_venue, 'Venue / Site Name', Icons.location_city_outlined),
        const SizedBox(height: 11),
        _field(_location, 'Place / Location', Icons.place_outlined),
        const SizedBox(height: 11),
        Row(children: [Expanded(child: _selectBox(Icons.calendar_month_outlined, '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}', () async { final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime(2100)); if (d != null) setState(() => _date = d); })), const SizedBox(width: 10), Expanded(child: _dropdown(Icons.favorite_border_rounded, _eventType, ['Wedding', 'Reception', 'Birthday', 'Corporate', 'Other'], (v) => setState(() => _eventType = v))) ]),
        const SizedBox(height: 10),
        Row(children: [Expanded(child: _selectBox(Icons.access_time_rounded, _time.format(context), () async { final t = await showTimePicker(context: context, initialTime: _time); if (t != null) setState(() => _time = t); })), const SizedBox(width: 10), Expanded(child: _field(_wage, 'Wage (₹)', Icons.payments_outlined, number: true))]),
        const SizedBox(height: 10),
        Row(children: [Expanded(child: _field(_km, 'KM (Kilometers)', Icons.route_outlined, number: true)), const SizedBox(width: 10), Expanded(child: _field(_plates, 'Plates / Box', Icons.groups_2_outlined, number: true, integer: true))]),
        const SizedBox(height: 10),
        _field(_charges, 'Other Charges (₹)', Icons.receipt_long_outlined, number: true),
        const SizedBox(height: 10),
        _field(_note, 'Notes (Optional)', Icons.edit_note_rounded, maxLines: 2),
        const SizedBox(height: 15),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: scheme.primary.withOpacity(.075), borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('SUMMARY', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w900, letterSpacing: .4)),
          const SizedBox(height: 9), _summaryLine('Wage', _wageValue), _summaryLine('TA (${_kmValue.toStringAsFixed(_kmValue % 1 == 0 ? 0 : 1)} KM × ₹3)', _ta), _summaryLine('Other charges', _chargesValue),
          Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Divider(color: scheme.primary.withOpacity(.18))),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Total', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w900, fontSize: 18)), Text('₹${_total.toStringAsFixed(0)}', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w900, fontSize: 20))]),
        ])),
        const SizedBox(height: 17),
        SizedBox(height: 54, child: FilledButton.icon(onPressed: _saving ? null : _save, icon: const Icon(Icons.add_rounded, size: 24), label: Text(_saving ? 'Creating...' : 'Create Work', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)))),
      ]),
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon, {bool number = false, bool integer = false, int maxLines = 1}) => TextField(
    controller: controller, maxLines: maxLines, keyboardType: number ? TextInputType.numberWithOptions(decimal: !integer) : TextInputType.text,
    decoration: InputDecoration(prefixIcon: Icon(icon, size: 21), labelText: label, filled: true, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15), border: OutlineInputBorder(borderRadius: BorderRadius.circular(17))),
  );
  Widget _selectBox(IconData icon, String value, VoidCallback onTap) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: InputDecorator(decoration: InputDecoration(prefixIcon: Icon(icon, size: 20), border: OutlineInputBorder(borderRadius: BorderRadius.circular(17)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14)), child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)));
  Widget _dropdown(IconData icon, String value, List<String> values, ValueChanged<String> onChanged) => DropdownButtonFormField<String>(value: value, decoration: InputDecoration(prefixIcon: Icon(icon, size: 20), border: OutlineInputBorder(borderRadius: BorderRadius.circular(17)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14)), items: values.map((v) => DropdownMenuItem(value: v, child: Text(v, style: const TextStyle(fontSize: 13)))).toList(), onChanged: (v) { if (v != null) onChanged(v); });
  Widget _summaryLine(String label, double value) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(label, style: const TextStyle(fontSize: 14))), Text('₹${value.toStringAsFixed(0)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))]));

  Future<void> _save() async {
    if (_venue.text.trim().isEmpty || _location.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter venue and location.'))); return;
    }
    if (_total <= 0) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid wage or other charge.'))); return; }
    setState(() => _saving = true);
    final provider = context.read<CateringProvider>();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final amount = _total;
    final timeText = _time.format(context);
    final work = WorkItem(
      id: id, number: '${provider.works.length + 1}'.padLeft(2, '0'), venue: _venue.text.trim(), location: _location.text.trim(), date: _date,
      reportingTime: timeText, eventType: _eventType, paxCount: _plates.text.trim().isEmpty ? 'General' : _plates.text.trim(), note: _note.text.trim(),
      amount: amount, balance: amount, isPaid: false, status: 'Pending', wage: _wageValue, kilometers: _kmValue, taAmount: _ta,
      platesBox: int.tryParse(_plates.text.trim()) ?? 0, otherCharges: _chargesValue,
    );
    await provider.addWork(work);
    NotificationService.scheduleWorkReminder(work);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Work created successfully.')));
    Navigator.pop(context);
  }
}
