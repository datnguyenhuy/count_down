import 'package:flutter/material.dart';

import 'rules_data.dart';

class RulesPage extends StatelessWidget {
  const RulesPage({super.key, required this.rule});

  final GameRule rule;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('Luật ${rule.title}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(rule.subtitle, style: TextStyle(color: scheme.onSurfaceVariant)),
          if (rule.note != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0x33FFB300),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x66FFB300)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFFFFB300)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(rule.note!)),
                ],
              ),
            ),
          ],
          for (final section in rule.sections) ...[
            const SizedBox(height: 20),
            Text(
              section.title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in section.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 8, right: 10),
                      child: Icon(Icons.circle, size: 6),
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(fontSize: 15, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
