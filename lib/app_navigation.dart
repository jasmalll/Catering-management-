import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/catering_provider.dart';
import 'models/catering_models.dart';
import 'screens/work_details_page.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
String? pendingNotificationWorkId;

void openWorkDetailsById(String workId) {
  final context = appNavigatorKey.currentContext;
  if (context == null) { pendingNotificationWorkId = workId; return; }
  final provider = Provider.of<CateringProvider>(context, listen: false);
  final work = provider.works.where((item) => item.id == workId).cast<WorkItem?>().firstWhere((item) => item != null, orElse: () => null);
  if (work == null) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This work is no longer available.')));
    return;
  }
  appNavigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => WorkDetailsPage(workId: workId)));
}
