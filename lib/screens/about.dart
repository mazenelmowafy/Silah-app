import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/widgets.dart';
import '../data/providers.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('about'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AppCard(child: Text(tr('about_body'), style: const TextStyle(fontSize: 16, height: 1.6))),
        SectionTitle(tr('sources')),
        AppCard(child: Text(tr('sources_body'), style: const TextStyle(fontSize: 15, height: 1.6))),
        SectionTitle(tr('azkar')),
        AppCard(child: Text(tr('reviewed_note'), style: const TextStyle(fontSize: 15, height: 1.6))),
      ]),
    );
  }
}

class BatteryScreen extends ConsumerWidget {
  const BatteryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('battery_title'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AppCard(child: Text(tr('battery_body'), style: const TextStyle(fontSize: 17, height: 1.8))),
      ]),
    );
  }
}
