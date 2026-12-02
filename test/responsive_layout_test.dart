import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rukun/ui/molecules/metric_card.dart';
import 'package:rukun/ui/pages/login_page.dart';
import 'package:rukun/ui/templates/responsive_content.dart';
import 'package:rukun/ui/templates/responsive_grid.dart';
import 'package:rukun/ui/theme/app_spacing.dart';
import 'package:rukun/ui/theme/app_theme.dart';

void main() {
  test('spacing adapts without growing indefinitely on desktop', () {
    const narrow = AppSpacing.forWidth(320);
    const phone = AppSpacing.forWidth(390);
    const desktop = AppSpacing.forWidth(1440);
    expect(narrow.page, lessThan(phone.page));
    expect(phone.page, lessThan(desktop.page));
    expect(narrow.md, lessThan(phone.md));
    expect(phone.md, lessThan(desktop.md));
    expect(desktop.section, const AppSpacing.forWidth(2560).section);
    expect(narrow.pageWithAction(0).bottom, narrow.lg);
    expect(
      narrow.pageWithAction(80).bottom - narrow.pageWithAction(56).bottom,
      24,
    );
  });

  for (final width in [320.0, 360.0, 390.0, 768.0, 1440.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('statistics fit width $width and text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: appTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: ResponsiveContent(
                child: Builder(
                  builder: (context) => ListView(
                    padding: AppSpacing.of(context).pagePadding,
                    children: [
                      ResponsiveGrid(
                        minItemWidth: 150,
                        children: [
                          for (var i = 0; i < 6; i++)
                            MetricCard(
                              key: ValueKey(i),
                              label: i.isEven ? 'Sedang dikerjakan' : 'Selesai',
                              value: i,
                              icon: Icons.task_alt,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final first = tester.getRect(find.byKey(const ValueKey(0)));
        final second = tester.getRect(find.byKey(const ValueKey(1)));
        if (width == 320) {
          expect(second.top, greaterThan(first.bottom));
        } else if (scale == 1) {
          expect(second.top, first.top);
          expect(second.left, greaterThan(first.right));
        }
        if (width == 360 || width == 390) {
          if (scale == 1) {
            final third = tester.getRect(find.byKey(const ValueKey(2)));
            expect(third.top, greaterThan(first.bottom));
          } else {
            expect(second.top, greaterThan(first.bottom));
          }
        }
        for (var i = 0; i < 6; i++) {
          final rect = tester.getRect(find.byKey(ValueKey(i)));
          final card = tester.getRect(
            find.descendant(
              of: find.byKey(ValueKey(i)),
              matching: find.byType(Card),
            ),
          );
          for (var j = 0; j < i; j++) {
            final other = tester.getRect(
              find.descendant(
                of: find.byKey(ValueKey(j)),
                matching: find.byType(Card),
              ),
            );
            if (other.top == card.top) {
              expect(card.height, other.height);
            }
          }
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(width));
        }
      });
    }
  }

  testWidgets('login fits a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(home: LoginPage(onLogin: (_, _) async {})),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(TextFormField).first).right,
      lessThanOrEqualTo(320),
    );
  });
}
