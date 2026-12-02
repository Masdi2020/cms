import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rukun/models/event_member.dart';
import 'package:rukun/ui/molecules/metric_card.dart';
import 'package:rukun/ui/pages/event_page.dart';

import 'refactor_test.dart' show MemoryService;

class MembershipService extends MemoryService {
  Object? removedId;
  @override
  Future<void> remove(String table, Object id) async {
    removedId = id;
    tables[table]!.removeWhere((row) => row['id'] == id);
  }
}

void main() {
  test('groups by user ID and retains every editable membership', () {
    final rows = [
      {'id': 1, 'user_id': 'a', 'division_id': 1},
      {'id': 2, 'user_id': 'b', 'division_id': 1},
      {'id': 3, 'user_id': 'a', 'division_id': 2},
    ];
    final people = EventMember.group(rows);
    expect(people.map((p) => p.userId), ['a', 'b']);
    expect(people.first.memberships.map((m) => m['id']), [1, 3]);
    expect(people.first.memberships.first, same(rows.first));
    expect(EventMember.group([]), isEmpty);
  });

  testWidgets('event counts people once and keeps per-division actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(401, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = MembershipService();
    service.tables.addAll({
      'events': [
        {'id': 1, 'title': 'Demo'},
      ],
      'users': [
        {'id': 'a', 'name': 'Dimas', 'email': 'a@example.test'},
        {'id': 'b', 'name': 'Dimas Ramadhani', 'email': 'b@example.test'},
      ],
      'divisions': [
        {'id': 1, 'event_id': 1, 'name': 'Acara'},
        {'id': 2, 'event_id': 1, 'name': 'Publikasi'},
      ],
      'members': [
        {'id': 1, 'user_id': 'a', 'division_id': 1},
        {'id': 2, 'user_id': 'a', 'division_id': 2},
        {'id': 3, 'user_id': 'b', 'division_id': 2},
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: EventPage(
          service: service,
          event: {'id': 1, 'title': 'Demo'},
          profile: {'role': 'admin'},
          users: [
            {'id': 'a', 'name': 'Dimas', 'email': 'a@example.test'},
            {'id': 'b', 'name': 'Dimas Ramadhani', 'email': 'b@example.test'},
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final count = tester
        .widgetList<MetricCard>(find.byType(MetricCard))
        .singleWhere((card) => card.label == 'Anggota');
    expect(count.value, 2);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Anggota'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FloatingActionButton>(find.byType(FloatingActionButton))
          .heroTag,
      isNull,
    );
    await tester.tap(find.text('Ringkasan'));
    await tester.pump();
    expect(find.byType(FloatingActionButton), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Anggota'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dimas'), findsOneWidget);
    expect(find.text('Dimas Ramadhani'), findsOneWidget);
    expect(find.text('Acara • Publikasi'), findsOneWidget);
    await tester.tap(find.byTooltip('Kelola divisi anggota').first);
    await tester.pumpAndSettle();
    expect(find.text('Divisi Dimas'), findsOneWidget);
    expect(find.byTooltip('Edit divisi Acara'), findsOneWidget);
    expect(find.byTooltip('Keluarkan dari Publikasi'), findsOneWidget);
    await tester.tap(find.byTooltip('Keluarkan dari Acara'));
    await tester.pumpAndSettle();
    expect(find.text('Keluarkan dari Acara?'), findsOneWidget);
    expect(
      find.textContaining('Dimas akan dikeluarkan dari divisi Acara.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(service.removedId, isNull);
    expect(find.text('Acara • Publikasi'), findsOneWidget);

    await tester.tap(find.text('Dimas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit divisi Acara'));
    await tester.pumpAndSettle();
    expect(find.text('Edit divisi Dimas'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(service.saved, {'division_id': 1, 'user_id': 'a'});

    await tester.tap(find.text('Dimas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Keluarkan dari Acara'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluarkan'));
    await tester.pumpAndSettle();
    expect(service.removedId, 1);
    expect(service.tables['members']!.map((row) => row['id']), [2, 3]);
    expect(find.text('Dimas'), findsOneWidget);
    expect(find.text('Acara • Publikasi'), findsNothing);
    expect(find.text('Dimas dikeluarkan dari divisi Acara.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
