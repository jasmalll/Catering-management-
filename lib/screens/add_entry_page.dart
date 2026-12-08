import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/catering_models.dart';
import '../providers/catering_provider.dart';
import '../services/notification_service.dart';
import '../theme/cp_design.dart';
import '../widgets/cp_widgets.dart';
import 'expenses_page.dart';

class AddEntryPage extends StatefulWidget {
  const AddEntryPage({super.key});
  @override
  State<AddEntryPage> createState() => _AddEntryPageState();
}

class _AddEntryPageState extends State<AddEntryPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New entry')),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(CpSpace.pagePad, CpSpace.s, CpSpace.pagePad, 32),
          children: [
            CpSegmented(
              labels: const ['Work', 'Expense'],
              index: 0,
              onChanged: (i) {
                if (i == 1) {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesPage(openAddOnLoad: true)));
                }
              },
            ),
            const SizedBox(height: CpSpace.xl),
            const _WorkEntryForm(),
          ],
        ),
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
    final p = CpPalette.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Create a work', style: CpText.title(context)),
      const SizedBox(height: 4),
      Text('Record a new catering booking', style: CpText.caption(context)),
      const SizedBox(height: CpSpace.xl),
      _label('Venue'),
      _field(_venue, 'Venue / site name', Icons.location_city_outlined),
      const SizedBox(height: 12),
      _field(_location, 'Place / location', Icons.place_outlined),
      const SizedBox(height: CpSpace.xl),
      _label('Schedule'),
      Row(children: [
        Expanded(child: _selectBox(Icons.calendar_month_outlined, '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}', () async {
          final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime(2100));
          if (d != null) setState(() => _date = d);
        })),
        const SizedBox(width: 10),
        Expanded(child: _selectBox(Icons.access_time_rounded, _time.format(context), () async {
          final t = await showTimePicker(context: context, initialTime: _time);
          if (t != null) setState(() => _time = t);
        })),
      ]),
      const SizedBox(height: 12),
      _dropdown(Icons.celebration_outlined, _eventType, ['Wedding', 'Reception', 'Birthday', 'Corporate', 'Other'], (v) => setState(() => _eventType = v)),
      const SizedBox(height: CpSpace.xl),
      _label('Billing'),
      Row(children: [
        Expanded(child: _field(_wage, 'Wage (₹)', Icons.payments_outlined, number: true)),
        const SizedBox(width: 10),
        Expanded(child: _field(_km, 'Kilometers', Icons.route_outlined, number: true)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _field(_plates, 'Plates / box', Icons.groups_2_outlined, number: true, integer: true)),
        const SizedBox(width: 10),
        Expanded(child: _field(_charges, 'Other (₹)', Icons.receipt_long_outlined, number: true)),
      ]),
      const SizedBox(height: 12),
      _field(_note, 'Notes (optional)', Icons.edit_note_rounded, maxLines: 2),
      const SizedBox(height: CpSpace.xl),
      CpCard(
        color: p.brandSoft,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('SUMMARY', style: TextStyle(color: p.brand, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.1)),
          const SizedBox(height: 10),
          _summaryLine('Wage', _wageValue),
          _summaryLine('TA (${_kmValue.toStringAsFixed(_kmValue % 1 == 0 ? 0 : 1)} KM × ₹3)', _ta),
          _summaryLine('Other charges', _chargesValue),
          Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Divider(color: p.brand.withOpacity(.2))),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Total', style: TextStyle(color: p.brand, fontWeight: FontWeight.w800, fontSize: 16)),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: Text(cpMoney(_total), key: ValueKey<double>(_total), style: TextStyle(color: p.brand, fontWeight: FontWeight.w800, fontSize: 22, letterSpacing: -.6)),
            ),
          ]),
        ]),
      ),
      const SizedBox(height: CpSpace.xl),
      FilledButton.icon(
        onPressed: _saving ? null : _save,
        icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check_rounded, size: 22),
        label: Text(_saving ? 'Creating…' : 'Create work'),
      ),
    ]);
  }

  Widget _label(String text) => Padding(padding: const EdgeInsets.only(left: 2, bottom: 10), child: Text(text.toUpperCase(), style: CpText.overline(context)));

  Widget _field(TextEditingController controller, String label, IconData icon, {bool number = false, bool integer = false, int maxLines = 1}) => TextField(
        controller: controller,
        maxLines: maxLines,
        textCapitalization: number ? TextCapitalization.none : TextCapitalization.words,
        keyboardType: number ? TextInputType.numberWithOptions(decimal: !integer) : TextInputType.text,
        decoration: InputDecoration(prefixIcon: Icon(icon, size: 20), labelText: label),
      );

  Widget _selectBox(IconData icon, String value, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CpRadius.field),
        child: InputDecorator(
          decoration: InputDecoration(prefixIcon: Icon(icon, size: 20), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16)),
          child: Text(value, style: CpText.body(context).copyWith(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
        ),
      );

  Widget _dropdown(IconData icon, String value, List<String> values, ValueChanged<String> onChanged) => DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(prefixIcon: Icon(icon, size: 20), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14)),
        items: values.map((v) => DropdownMenuItem(value: v, child: Text(v, style: CpText.body(context).copyWith(fontWeight: FontWeight.w600)))).toList(),
        onChanged: (v) { if (v != null) onChanged(v); },
      );

  Widget _summaryLine(String label, double value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(label, style: CpText.body(context).copyWith(color: CpPalette.of(context).muted))),
          Text(cpMoney(value), style: CpText.amount(context, size: 14)),
        ]),
      );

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
