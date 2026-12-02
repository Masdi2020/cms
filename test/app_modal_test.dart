import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rukun/models/form_field.dart';
import 'package:rukun/ui/organisms/record_editor.dart';
import 'package:rukun/ui/organisms/confirm_delete.dart';

void main() {
  testWidgets(
    'mobile editor keeps actions above keyboard and scrolls long forms',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                child: const Text('Open'),
                onPressed: () => editRecord(
                  context,
                  title: 'Tambah event',
                  fields: [
                    for (var i = 0; i < 8; i++) Field('field$i', 'Field $i'),
                  ],
                  save: (_) async {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      final saveButton = tester.getRect(
        find.widgetWithText(FilledButton, 'Simpan'),
      );
      expect(saveButton.bottom, lessThanOrEqualTo(544));
      expect(saveButton.top, greaterThan(0));
      await tester.ensureVisible(find.byType(TextFormField).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets('mobile editor blocks closing and duplicate saves while busy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final saved = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Open'),
              onPressed: () => editRecord(
                context,
                title: 'Edit',
                fields: const [Field('name', 'Nama')],
                save: (_) {
                  calls++;
                  return saved.future;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Dimas');
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(calls, 1);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Batal'))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.ancestor(
              of: find.byType(CircularProgressIndicator),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    expect(find.byType(BottomSheet), findsOneWidget);
    saved.complete();
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });

  for (final width in [390.0, 1000.0]) {
    testWidgets(
      'confirmation uses appropriate surface at width $width and cancels safely',
      (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        bool? confirmed;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  child: const Text('Delete'),
                  onPressed: () async {
                    confirmed = await confirmDelete(context, 'Tugas');
                  },
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(
          find.byType(BottomSheet),
          width < 600 ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(AlertDialog),
          width >= 600 ? findsOneWidget : findsNothing,
        );
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(confirmed, isFalse);
      },
    );
  }
}
