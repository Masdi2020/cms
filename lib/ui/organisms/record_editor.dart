import '../templates/app_modal.dart';
import '../theme/app_spacing.dart';

import 'package:flutter/material.dart';

import '../../models/db_row.dart';
import '../../models/form_field.dart';
import '../../requests/record_request.dart';
import '../../utils/error_message.dart';

Future<bool?> editRecord(
  BuildContext context, {
  required String title,
  required List<Field> fields,
  DbRow? initial,
  required Future<void> Function(DbRow) save,
}) => showAppModal<bool>(
  context: context,
  dismissible: false,
  builder: (_, bottomSheet) => _Editor(
    title: title,
    fields: fields,
    initial: initial ?? {},
    save: save,
    bottomSheet: bottomSheet,
  ),
);

class _Editor extends StatefulWidget {
  const _Editor({
    required this.title,
    required this.fields,
    required this.initial,
    required this.save,
    required this.bottomSheet,
  });
  final bool bottomSheet;
  final String title;
  final List<Field> fields;
  final DbRow initial;
  final Future<void> Function(DbRow) save;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final form = GlobalKey<FormState>();
  late final values = Map<String, dynamic>.from(widget.initial);
  late final controllers = {
    for (final f in widget.fields)
      f.key: TextEditingController(
        text: widget.initial[f.key]?.toString() ?? '',
      ),
  };
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    late final DbRow row;
    try {
      row = RecordRequest.prepare(widget.fields, {
        for (final field in widget.fields)
          field.key: field.options == null
              ? controllers[field.key]!.text
              : values[field.key],
      });
    } on FormatException catch (e) {
      setState(() => error = e.message);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.save(row);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = errorMessage(e);
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AppModal(
      bottomSheet: widget.bottomSheet,
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (index, f) in widget.fields.indexed)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: index == widget.fields.length - 1
                        ? 0
                        : AppSpacing.of(context).lg,
                  ),
                  child: f.options != null
                      ? DropdownButtonFormField<String>(
                          initialValue:
                              f.options!.containsKey(values[f.key]?.toString())
                              ? values[f.key]?.toString()
                              : null,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: f.label),
                          items: f.options!.entries
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(
                                    e.value,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: busy ? null : (v) => values[f.key] = v,
                          validator: (v) => f.required && v == null
                              ? 'Pilih ${f.label.toLowerCase()}'
                              : null,
                        )
                      : TextFormField(
                          controller: controllers[f.key],
                          enabled: !busy,
                          maxLines: f.lines,
                          minLines: f.lines > 1 ? 2 : 1,
                          keyboardType: switch (f.kind) {
                            'email' => TextInputType.emailAddress,
                            'url' => TextInputType.url,
                            'phone' => TextInputType.phone,
                            _ =>
                              f.lines > 1
                                  ? TextInputType.multiline
                                  : TextInputType.text,
                          },
                          textCapitalization:
                              f.kind == 'email' ||
                                  f.kind == 'url' ||
                                  f.kind == 'password'
                              ? TextCapitalization.none
                              : TextCapitalization.sentences,
                          readOnly: f.kind == 'date' || f.kind == 'datetime',
                          decoration: InputDecoration(
                            labelText: f.label,
                            suffixIcon: f.kind.startsWith('date')
                                ? const Icon(Icons.calendar_month_outlined)
                                : f.kind == 'password'
                                ? IconButton(
                                    tooltip:
                                        values['obscure_${f.key}'] as bool? ??
                                            true
                                        ? 'Tampilkan kata sandi'
                                        : 'Sembunyikan kata sandi',
                                    onPressed: () => setState(() {
                                      values['obscure_${f.key}'] =
                                          !(values['obscure_${f.key}']
                                                  as bool? ??
                                              true);
                                    }),
                                    icon: Icon(
                                      (values['obscure_${f.key}'] as bool? ??
                                              true)
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  )
                                : null,
                          ),
                          obscureText:
                              f.kind == 'password' &&
                              (values['obscure_${f.key}'] as bool? ?? true),
                          textInputAction: f.lines > 1
                              ? TextInputAction.newline
                              : TextInputAction.next,
                          onTap: f.kind.startsWith('date')
                              ? () async {
                                  final now = DateTime.now();
                                  final initialDate =
                                      DateTime.tryParse(
                                        controllers[f.key]!.text,
                                      )?.toLocal() ??
                                      now;
                                  final earliest = initialDate.isBefore(now)
                                      ? initialDate
                                      : now;
                                  final latest = initialDate.isAfter(now)
                                      ? initialDate
                                      : now;
                                  final date = await showDatePicker(
                                    context: context,
                                    initialDate: initialDate,
                                    // Rolling range also includes existing historical dates.
                                    firstDate: DateTime(earliest.year - 100),
                                    lastDate: DateTime(
                                      latest.year + 100,
                                      12,
                                      31,
                                    ),
                                  );
                                  if (date == null || !context.mounted) {
                                    return;
                                  }
                                  var selected = date;
                                  if (f.kind == 'datetime') {
                                    final time = await showTimePicker(
                                      context: context,
                                      initialTime: TimeOfDay.now(),
                                    );
                                    if (time == null) return;
                                    selected = DateTime(
                                      date.year,
                                      date.month,
                                      date.day,
                                      time.hour,
                                      time.minute,
                                    );
                                  }
                                  controllers[f.key]!.text = f.kind == 'date'
                                      ? selected.toIso8601String().substring(
                                          0,
                                          10,
                                        )
                                      : selected.toIso8601String();
                                }
                              : null,
                          validator: (v) => RecordRequest.validateField(f, v),
                        ),
                ),
              if (error != null)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(AppSpacing.of(context).md),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton.tonal(
          onPressed: busy ? null : () => Navigator.pop(context),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest,
            foregroundColor: Theme.of(context).colorScheme.primary,
          ),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: busy ? null : submit,
          child: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    ),
  );
}
