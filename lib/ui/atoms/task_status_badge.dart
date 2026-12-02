import 'package:flutter/material.dart';

import '../../models/task_labels.dart';
import 'label_badge.dart';

class TaskStatusBadge extends StatelessWidget {
  const TaskStatusBadge({super.key, required this.status});
  final String status;

  @override
  Widget build(BuildContext context) => LabelBadge(
    label: statusLabels[status] ?? 'Status tidak dikenal',
    tone: switch (status) {
      'in_progress' => BadgeTone.amber,
      'done' => BadgeTone.green,
      _ => BadgeTone.neutral,
    },
  );
}
