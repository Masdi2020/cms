import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rukun/ui/templates/action_hero.dart';

void main() {
  testWidgets('action moves and changes label during navigation', (
    tester,
  ) async {
    Widget action(String label) => ActionHero(
      tag: 'action',
      child: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () {},
        label: Text(label),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      Scaffold(floatingActionButton: action('Tambah tugas')),
                ),
              ),
              child: const Text('Detail'),
            ),
            bottomNavigationBar: NavigationBar(
              destinations: [
                NavigationDestination(
                  icon: Icon(Icons.home),
                  label: 'Ringkasan',
                ),
                NavigationDestination(icon: Icon(Icons.group), label: 'Divisi'),
              ],
            ),
            floatingActionButton: action('Tambah divisi'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Detail'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('Tambah divisi'), findsOneWidget);
    expect(find.text('Tambah tugas'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Tambah tugas'), findsOneWidget);
    Navigator.of(tester.element(find.text('Tambah tugas'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Tambah divisi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
