import 'package:flutter/material.dart';
import 'mobile_profile.dart';
import 'web_profile.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= 1024) {
      return const WebProfile();
    }
    return const MobileProfile();
  }
}
