import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/notification_service.dart';
import '../providers/catering_provider.dart';
import '../theme/caterpro_theme_controller.dart';
import '../theme/cp_design.dart';
import '../widgets/cp_widgets.dart';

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
    final p = CpPalette.of(context);
    final controller = context.watch<CaterProThemeController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [IconButton(tooltip: 'Refresh diagnostics', onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(CpSpace.pagePad, CpSpace.s, CpSpace.pagePad, 32),
        children: [
          _group('Appearance', [
            _SwitchRow(
              icon: controller.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              title: 'Dark appearance',
              subtitle: controller.isDark ? 'Dark theme is active' : 'Light theme is active',
              value: controller.isDark,
              onChanged: controller.setDark,
            ),
          ]),
          const SizedBox(height: CpSpace.xxl),
          _group('Notifications', [
            _NavRow(
              icon: Icons.timelapse_rounded,
              title: 'Work reminder',
              subtitle: '8:00 PM on the day before each work',
            ),
            _NavRow(
              icon: Icons.notifications_active_outlined,
              title: 'Send test notification',
              subtitle: 'Check that reminders reach this device',
              onTap: _testNotification,
              chevron: true,
            ),
            _NavRow(
              icon: Icons.monitor_heart_outlined,
              title: 'Notification diagnostics',
              subtitle: _loading ? 'Checking notification status…' : '$_pendingCount scheduled reminder(s)',
              onTap: () => setState(() => _diagnosticsExpanded = !_diagnosticsExpanded),
              trailing: AnimatedRotation(turns: _diagnosticsExpanded ? .5 : 0, duration: const Duration(milliseconds: 200), child: Icon(Icons.keyboard_arrow_down_rounded, color: p.faint)),
            ),
          ]),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _diagnosticsExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: CpSpace.m),
                    child: CpCard(
                      padding: EdgeInsets.zero,
                      child: Column(children: [
                        _diagnosticRow(Icons.schedule_rounded, 'Scheduled reminders', _loading ? 'Checking…' : '$_pendingCount'),
                        const Divider(),
                        _diagnosticRow(Icons.event_available_rounded, 'Last scheduled work', _lastWork),
                        const Divider(),
                        _diagnosticRow(Icons.calendar_today_rounded, 'Reporting date & time', _reporting),
                        const Divider(),
                        _diagnosticRow(Icons.notifications_none_rounded, 'Reminder date & time', _reminder),
                        const Divider(),
                        _diagnosticRow(Icons.alarm_on_rounded, 'Exact alarm permission', _loading ? 'Checking…' : _exactAllowed == null ? 'Not available' : _exactAllowed! ? 'Granted' : 'Not granted', valueColor: _exactAllowed == true ? p.success : _exactAllowed == false ? p.warning : null),
                        if (_lastError.isNotEmpty) ...[
                          const Divider(),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Icon(Icons.error_outline_rounded, color: p.danger, size: 20),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Last scheduling issue', style: TextStyle(fontWeight: FontWeight.w700, color: p.danger)),
                                const SizedBox(height: 4),
                                SelectableText(_lastError, style: CpText.caption(context)),
                              ])),
                            ]),
                          ),
                        ],
                      ]),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: CpSpace.xxl),
          _group('Data management', [
            _NavRow(icon: Icons.ios_share_rounded, title: 'Export backup', subtitle: 'Create and share a CaterPro JSON backup', onTap: _exportBackup, chevron: true),
            _NavRow(icon: Icons.settings_backup_restore_rounded, title: 'Restore backup', subtitle: 'Replace works and expenses from a backup file', onTap: _restoreBackup, chevron: true),
          ]),
          const SizedBox(height: CpSpace.l),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('If a reminder is not listed, check the scheduling issue above. Android may also require exact-alarm access on supported versions.', style: CpText.caption(context).copyWith(height: 1.4)),
          ),
        ],
      ),
    );
  }

  Widget _group(String title, List<Widget> rows) {
    final children = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      if (i > 0) children.add(const Divider(indent: 70));
      children.add(rows[i]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(left: 4, bottom: 10), child: Text(title.toUpperCase(), style: CpText.overline(context))),
      CpCard(padding: EdgeInsets.zero, child: Column(children: children)),
    ]);
  }

  Widget _diagnosticRow(IconData icon, String label, String value, {Color? valueColor}) {
    final p = CpPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        Icon(icon, size: 18, color: p.faint),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: CpText.body(context))),
        const SizedBox(width: 8),
        Flexible(child: Text(value, textAlign: TextAlign.end, maxLines: 2, overflow: TextOverflow.ellipsis, style: CpText.caption(context).copyWith(fontWeight: FontWeight.w700, color: valueColor ?? p.ink))),
      ]),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.title, required this.subtitle, this.onTap, this.chevron = false, this.trailing});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  final bool chevron;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final p = CpPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(CpRadius.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          CpIconBadge(icon: icon, size: 40),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: CpText.body(context).copyWith(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 2),
            Text(subtitle, style: CpText.caption(context)),
          ])),
          if (trailing != null) trailing! else if (chevron) Icon(Icons.chevron_right_rounded, color: p.faint),
        ]),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          CpIconBadge(icon: icon, size: 40),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: CpText.body(context).copyWith(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 2),
            Text(subtitle, style: CpText.caption(context)),
          ])),
          Switch(value: value, onChanged: onChanged),
        ]),
      );
}
