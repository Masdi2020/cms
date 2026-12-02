import 'package:flutter/material.dart';

import '../../models/task_labels.dart';
import 'label_badge.dart';

class TaskPriorityBadge extends StatelessWidget {
  const TaskPriorityBadge({super.key, required this.priority});
  final String priority;

  @override
  Widget build(BuildContext context) => LabelBadge(
    label: priorityLabels.containsKey(priority)
        ? 'Prioritas ${priorityLabels[priority]}'
        : 'Prioritas tidak dikenal',
    tone: switch (priority) {
      'low' => BadgeTone.blue,
      'medium' => BadgeTone.amber,
      'high' => BadgeTone.red,
      _ => BadgeTone.neutral,
    },
  );
}
