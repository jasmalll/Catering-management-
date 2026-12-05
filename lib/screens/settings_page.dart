import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/notification_service.dart';
import '../providers/catering_provider.dart';
import '../theme/caterpro_theme_controller.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _pendingCount = 0;
  bool? _exactAllowed;
  bool _loading = true;
  bool _diagnosticsExpanded = false;
  String _lastWork = 'No work scheduled yet';
  String _reporting = '—';
  String _reminder = '—';
  String _lastError = '';

  @override
  void initState() { super.initState(); _refresh(); }

  Future<void> _refresh() async {
    try {
      final pendingCount = await NotificationService.pendingReminderCount();
      final exact = await NotificationService.canScheduleExactAlarms();
      final box = await Hive.openBox('settings_box');
      if (!mounted) return;
      setState(() {
        _pendingCount = pendingCount;
        _exactAllowed = exact;
        _lastWork = box.get('notification_last_work', defaultValue: 'No work scheduled yet').toString();
        _reporting = box.get('notification_last_reporting_label')?.toString() ?? _format(box.get('notification_last_reporting')?.toString());
        _reminder = _format(box.get('notification_last_reminder')?.toString());
        _lastError = box.get('notification_last_error', defaultValue: '').toString();
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _lastError = e.toString(); _loading = false; });
    }
  }

  String _format(String? value) {
    if (value == null || value.isEmpty) return '—';
    try { return DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(value).toLocal()); }
    catch (_) { return value; }
  }

  Future<void> _testNotification() async {
    try {
      await NotificationService.showTestNotificationNow();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Test notification request sent. Check the notification panel.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Test failed: $e')));
    }
    await _refresh();
  }

  Future<void> _exportBackup() async {
    await context.read<CateringProvider>().exportBackup(context);
  }

  Future<void> _restoreBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore backup?'),
        content: const Text('Restoring replaces the current works and expenses with the data in the selected backup file. Export a backup first if you want to keep the current data.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Continue')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<CateringProvider>().restoreBackup(context);
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final controller = context.watch<CaterProThemeController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), actions: [IconButton(tooltip: 'Refresh diagnostics', onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
        _sectionTitle('Appearance', 'Make CaterPro comfortable to use'),
        _panel(child: SwitchListTile.adaptive(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          secondary: Icon(dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: theme.colorScheme.primary),
          title: const Text('Dark appearance', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(dark ? 'Dark theme is active' : 'Light theme is active'),
          value: controller.isDark,
          onChanged: controller.setDark,
        )),
        const SizedBox(height: 22),
        _sectionTitle('Notifications', 'Work reminders and delivery diagnostics'),
        _panel(child: Column(children: [
          InkWell(borderRadius: BorderRadius.circular(18), onTap: () => setState(() => _diagnosticsExpanded = !_diagnosticsExpanded), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17), child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: theme.colorScheme.primary.withOpacity(.10), borderRadius: BorderRadius.circular(13)), child: Icon(Icons.notifications_active_rounded, color: theme.colorScheme.primary)),
            const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Notification diagnostics', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)), const SizedBox(height: 3), Text(_loading ? 'Checking notification status…' : '$_pendingCount scheduled reminder(s)', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))])),
            AnimatedRotation(turns: _diagnosticsExpanded ? .5 : 0, duration: const Duration(milliseconds: 200), child: const Icon(Icons.keyboard_arrow_down_rounded, size: 28)),
          ]))),
          AnimatedCrossFade(firstChild: const SizedBox(width: double.infinity), secondChild: Column(children: [
            const Divider(height: 1), _diagnosticRow(Icons.schedule_rounded, 'Scheduled reminders', _loading ? 'Checking…' : '$_pendingCount'), const Divider(height: 1),
            _diagnosticRow(Icons.event_available_rounded, 'Last scheduled work', _lastWork), const Divider(height: 1),
            _diagnosticRow(Icons.calendar_today_rounded, 'Reporting date & time', _reporting), const Divider(height: 1),
            _diagnosticRow(Icons.notifications_active_outlined, 'Reminder date & time', _reminder), const Divider(height: 1),
            _diagnosticRow(Icons.alarm_on_rounded, 'Exact alarm permission', _loading ? 'Checking…' : _exactAllowed == null ? 'Not available' : _exactAllowed! ? 'Granted' : 'Not granted', valueColor: _exactAllowed == true ? Colors.green : _exactAllowed == false ? Colors.orange : null),
            if (_lastError.isNotEmpty) ...[const Divider(height: 1), Padding(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.error_outline_rounded, color: Colors.red), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Last scheduling issue', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.red)), const SizedBox(height: 4), SelectableText(_lastError, style: theme.textTheme.bodySmall)]))]))],
          ]), crossFadeState: _diagnosticsExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst, duration: const Duration(milliseconds: 240)),
        ])),
        const SizedBox(height: 12),
        SizedBox(height: 48, child: OutlinedButton.icon(onPressed: _testNotification, icon: const Icon(Icons.notifications_active_outlined), label: const Text('Send test notification'))),
        const SizedBox(height: 8),
        SizedBox(height: 48, child: FilledButton.tonalIcon(onPressed: _refresh, icon: const Icon(Icons.sync_rounded), label: const Text('Refresh diagnostics'))),
        const SizedBox(height: 22),
        _sectionTitle('Data management', 'Keep a safe copy of your business records'),
        _panel(child: Column(children: [
          ListTile(
            leading: Icon(Icons.cloud_upload_outlined, color: theme.colorScheme.primary),
            title: const Text('Export backup', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Create and share a CaterPro JSON backup'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _exportBackup,
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.settings_backup_restore_rounded, color: theme.colorScheme.primary),
            title: const Text('Restore backup', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Restore works and expenses from a backup file'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _restoreBackup,
          ),
        ])),
        const SizedBox(height: 22),
        _sectionTitle('Reminder rule', 'Automatic work notification'),
        _panel(child: ListTile(leading: Icon(Icons.timelapse_rounded, color: theme.colorScheme.primary), title: const Text('8:00 PM on the day before work', style: TextStyle(fontWeight: FontWeight.w800)), subtitle: const Text('A reminder is scheduled the evening before each work date.'))),
        const SizedBox(height: 12),
        Text('If a reminder is not listed, check the work save flow and scheduling error above. Android may also require exact-alarm access on supported versions.', style: theme.textTheme.bodySmall?.copyWith(color: theme.textTheme.bodySmall?.color?.withOpacity(.72))),
      ]),
    );
  }

  Widget _sectionTitle(String title, String subtitle) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)), const SizedBox(height: 3), Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(.7)))]));
  Widget _panel({required Widget child}) => Container(decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18), border: Border.all(color: Theme.of(context).dividerColor)), child: child);
  Widget _diagnosticRow(IconData icon, String label, String value, {Color? valueColor}) => Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Row(children: [Icon(icon, size: 19, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 11), Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)), const SizedBox(width: 8), Flexible(child: Text(value, textAlign: TextAlign.end, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w800, color: valueColor), maxLines: 2, overflow: TextOverflow.ellipsis))]));
}
