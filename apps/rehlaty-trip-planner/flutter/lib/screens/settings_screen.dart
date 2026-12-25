import "package:flutter/material.dart";

import "../state/app_state.dart";
import "../widgets/common_widgets.dart";

/// الإعدادات: الوضع الليلي ومعلومات عن التطبيق.
class SettingsScreen extends StatelessWidget {
  final AppState state;

  const SettingsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionTitle(title: "المظهر"),
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: const Text("الوضع الليلي"),
            subtitle: const Text("بيتحفظ اختيارك على الجهاز"),
            value: state.darkMode,
            onChanged: state.setDarkMode,
          ),
        ),
        const SectionTitle(title: "عن التطبيق"),
        const Card(
          child: ListTile(
            leading: Icon(Icons.info_outline),
            title: Text("رحلتي"),
            subtitle: Text(
              "تطبيق عربي لتخطيط رحلاتك: برنامج يوم بيوم، ميزانية "
              "ومصروفات، وقائمة تجهيز الشنطة، مع عد تنازلي لرحلتك الجاية. "
              "كل بياناتك محفوظة على جهازك بس، من غير حساب ومن غير إنترنت.",
            ),
          ),
        ),
      ],
    );
  }
}
