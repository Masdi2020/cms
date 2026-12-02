import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rukun/models/task_labels.dart';
import 'package:rukun/ui/atoms/task_status_badge.dart';
import 'package:rukun/ui/atoms/task_priority_badge.dart';
import 'package:rukun/ui/atoms/label_badge.dart';

void main() {
  for (final priority in [false, true]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        '${priority ? 'priority' : 'status'} badges have readable distinct colors in $brightness',
        (tester) async {
          final backgrounds = <Color>{};
          for (final status
              in (priority ? priorityLabels : statusLabels).entries) {
            final label = priority ? 'Prioritas ${status.value}' : status.value;
            await tester.pumpWidget(
              MaterialApp(
                theme: ThemeData(brightness: brightness),
                home: Scaffold(
                  body: MediaQuery(
                    data: const MediaQueryData(
                      textScaler: TextScaler.linear(2),
                    ),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: 150,
                        child: priority
                            ? TaskPriorityBadge(priority: status.key)
                            : TaskStatusBadge(status: status.key),
                      ),
                    ),
                  ),
                ),
              ),
            );
            expect(find.text(label), findsOneWidget);
            expect(tester.takeException(), isNull);
            final container = tester.widget<Container>(
              find.descendant(
                of: find.byType(LabelBadge),
                matching: find.byType(Container),
              ),
            );
            final background = (container.decoration! as BoxDecoration).color!;
            final foreground = tester
                .widget<Text>(find.text(label))
                .style!
                .color!;
            backgrounds.add(background);
            final luminances = [
              background.computeLuminance(),
              foreground.computeLuminance(),
            ]..sort();
            expect(
              (luminances.last + 0.05) / (luminances.first + 0.05),
              greaterThanOrEqualTo(4.5),
            );
          }
          expect(backgrounds.length, 3);
        },
      );
    }
  }
}
