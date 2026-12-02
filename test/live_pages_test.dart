import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rukun/models/db_row.dart';
import 'package:rukun/ui/pages/home_page.dart';
import 'package:rukun/ui/pages/event_page.dart';
import 'package:rukun/ui/pages/division_page.dart';
import 'package:rukun/ui/molecules/metric_card.dart';

import 'refactor_test.dart' show MemoryService;

class LivePagesService extends MemoryService {
  DbRow currentProfile = {
    'id': 'user-1',
    'role': 'admin',
    'name': 'Admin',
    'email': 'a@example.test',
  };
  @override
  Future<DbRow> profile() async => Map.of(currentProfile);
}

LivePagesService fixture() => LivePagesService()
  ..tables.addAll({
    'events': [
      {'id': 1, 'title': 'Event awal'},
    ],
    'divisions': [
      {'id': 1, 'event_id': 1, 'name': 'Divisi awal'},
    ],
    'users': [
      {'id': 'user-1', 'name': 'Admin', 'email': 'a@example.test'},
    ],
  });

void main() {
  testWidgets(
    'event title and statistics refresh and deletion removes stale UI',
    (tester) async {
      final service = fixture();
      await tester.pumpWidget(
        MaterialApp(
          home: EventPage(
            service: service,
            event: {'id': 1, 'title': 'Salinan lama'},
            profile: service.currentProfile,
            users: const [],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Event awal'), findsOneWidget);
      service.tables['events']!.single['title'] = 'Event baru';
      service.tables['tasks'] = [
        {'id': 1, 'division_id': 1, 'status': 'done'},
      ];
      service.emitChange();
      await tester.pumpAndSettle();
      expect(find.text('Event baru'), findsOneWidget);
      expect(
        tester
            .widgetList<MetricCard>(find.byType(MetricCard))
            .singleWhere((c) => c.label == 'Selesai')
            .value,
        1,
      );
      service.tables['events'] = [];
      service.emitChange();
      await tester.pumpAndSettle();
      expect(find.textContaining('Data sudah dihapus'), findsOneWidget);
      expect(find.text('Event baru'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      expect(service.watchers, isEmpty);
    },
  );

  testWidgets('division refreshes parent, name and permissions', (
    tester,
  ) async {
    final service = fixture();
    await tester.pumpWidget(
      MaterialApp(
        home: DivisionDetailPage(
          service: service,
          event: {'id': 1, 'title': 'Salinan lama'},
          division: {'id': 1, 'name': 'Nama lama'},
          profile: service.currentProfile,
          users: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    service.tables['divisions']!.single['name'] = 'Divisi baru';
    service.tables['events']!.single['title'] = 'Event baru';
    service.currentProfile = {...service.currentProfile, 'role': 'user'};
    service.emitChange();
    await tester.pumpAndSettle();
    expect(find.text('Divisi baru'), findsOneWidget);
    expect(find.text('Event baru'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(service.watchers, isEmpty);
  });

  testWidgets('home refreshes on resume and handles admin role removal', (
    tester,
  ) async {
    final service = fixture();
    await tester.pumpWidget(MaterialApp(home: HomePage(service: service)));
    await tester.pumpAndSettle();
    expect(find.text('Event awal'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pengguna'),
      ),
    );
    await tester.pumpAndSettle();
    service.currentProfile = {...service.currentProfile, 'role': 'user'};
    service.tables['events']!.single['title'] = 'Event setelah kembali';
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Event setelah kembali'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pengguna'),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
