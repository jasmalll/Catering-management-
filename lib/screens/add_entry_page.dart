import 'package:flutter/material.dart';
import 'works_page.dart';
import 'expenses_page.dart';

class AddEntryPage extends StatelessWidget {
  const AddEntryPage({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(appBar: AppBar(title: const Text('Add New Entry')), body: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('What would you like to add?', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
      const SizedBox(height: 6), Text('Choose a section to continue', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      const SizedBox(height: 24),
      _choice(context, icon: Icons.business_center_rounded, title: 'Work', subtitle: 'Create a new catering booking', color: theme.colorScheme.primary, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WorksPage(openAddOnLoad: true)))),
      const SizedBox(height: 14),
      _choice(context, icon: Icons.account_balance_wallet_rounded, title: 'Expenses', subtitle: 'Record a business expense', color: const Color(0xFF3979A8), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesPage(openAddOnLoad: true)))),
    ])));
  }
  Widget _choice(BuildContext context, {required IconData icon, required String title, required String subtitle, required Color color, required VoidCallback onTap}) => Card(child: InkWell(borderRadius: BorderRadius.circular(24), onTap: onTap, child: Padding(padding: const EdgeInsets.all(20), child: Row(children: [Container(width: 54, height: 54, decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(17)), child: Icon(icon, color: color, size: 27)), const SizedBox(width: 15), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)), const SizedBox(height: 3), Text(subtitle, style: Theme.of(context).textTheme.bodySmall)])), Icon(Icons.arrow_forward_ios_rounded, size: 17, color: color)]))));
}
