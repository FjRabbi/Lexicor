import 'package:flutter/material.dart';
import 'mobile_dashboard.dart';
import 'web_dashboard.dart';

class DashboardScreen extends StatelessWidget {
  final String currentLanguage;

  const DashboardScreen({super.key, required this.currentLanguage});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= 1024) {
      return WebDashboard(currentLanguage: currentLanguage);
    }
    return MobileDashboard(currentLanguage: currentLanguage);
  }
}
