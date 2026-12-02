class Field {
  const Field(
    this.key,
    this.label, {
    this.options,
    this.required = true,
    this.lines = 1,
    this.kind = 'text',
  });
  final String key, label, kind;
  final Map<String, String>? options;
  final bool required;
  final int lines;
}
