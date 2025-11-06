import 'package:flutter/material.dart';
import 'theme_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = <Color>[
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.purple,
      Colors.orange,
      Colors.teal,
      Colors.pink,
    ];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(color: Colors.white)),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Theme color',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<Color>(
            valueListenable: ThemeController.instance.primaryColor,
            builder: (context, current, _) {
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: colors.map((c) {
                  final selected = c.value == current.value;
                  return GestureDetector(
                    onTap: () => ThemeController.instance.setColor(c),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? Colors.white : Colors.white24,
                          width: selected ? 3 : 1,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 24),
          const Divider(color: Colors.white24),
          const SizedBox(height: 12),
          const Text(
            'Playback gestures',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<bool>(
            valueListenable: ThemeController.instance.doubleTapSkipEnabled,
            builder: (context, enabled, _) => SwitchListTile(
              value: enabled,
              onChanged: (v) => ThemeController.instance.setDoubleTapEnabled(v),
              title: const Text(
                'Enable double-tap to skip',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'Double-tap left/right to go previous/next',
                style: TextStyle(color: Colors.white60),
              ),
              activeColor: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<bool>(
            valueListenable: ThemeController.instance.miniPlayerEnabled,
            builder: (context, enabled, _) => SwitchListTile(
              value: enabled,
              onChanged: (v) =>
                  ThemeController.instance.setMiniPlayerEnabled(v),
              title: const Text(
                'Show mini-player',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'Display mini controls at the bottom',
                style: TextStyle(color: Colors.white60),
              ),
              activeColor: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
