import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rukun/ui/pages/task_page.dart';

import 'refactor_test.dart' show MemoryService;

class LiveService extends MemoryService {
  late void Function() changed;
  bool stopped = false;
  @override
  void Function() watchData(Set<String> tables, void Function() onChange) {
    expect(tables, containsAll(['tasks', 'users', 'comments', 'attachments']));
    changed = onChange;
    return () => stopped = true;
  }
}

void main() {
  testWidgets(
    'remote comments and attachments refresh and subscription closes',
    (tester) async {
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = LiveService();
      service.tables.addAll({
        'tasks': [
          {
            'id': 1,
            'division_id': 1,
            'title': 'Tugas',
            'status': 'todo',
            'priority': 'low',
            'version': 1,
          },
        ],
        'divisions': [
          {'id': 1, 'event_id': 1},
        ],
        'events': [
          {'id': 1},
        ],
      });
      await tester.pumpWidget(
        MaterialApp(
          home: TaskPage(
            service: service,
            task: {
              'id': 1,
              'title': 'Tugas',
              'status': 'todo',
              'priority': 'low',
            },
            users: const [],
            manager: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      service.tables['comments'] = [
        {'id': 1, 'task_id': 1, 'comment': 'Komentar pengguna B'},
      ];
      service.tables['attachments'] = [
        {'id': 1, 'task_id': 1, 'type': 'link', 'url': 'https://example.com'},
      ];
      service.changed();
      await tester.pumpAndSettle();
      expect(find.textContaining('Komentar pengguna B'), findsOneWidget);
      expect(find.text('https://example.com'), findsOneWidget);
      service.tables['tasks']!.single['title'] = 'Judul terbaru';
      service.tables['tasks']!.single['status'] = 'done';
      service.changed();
      await tester.pumpAndSettle();
      expect(find.text('Judul terbaru'), findsOneWidget);
      service.tables['comments'] = [];
      service.tables['attachments'] = [];
      service.changed();
      await tester.pumpAndSettle();
      expect(find.textContaining('Komentar pengguna B'), findsNothing);
      expect(find.text('https://example.com'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      expect(service.stopped, isTrue);
      service.changed();
      expect(tester.takeException(), isNull);
    },
  );
}
