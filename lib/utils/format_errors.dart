List<String> extractErrorMessages(dynamic errorData) {
  final messages = <String>{};
  const wrappers = {
    'errors',
    'data',
    'message',
    'detail',
    'non_field_errors',
    '__all__',
  };
  const metadata = {'type', 'code', 'status', 'attr'};
  String label(String path) {
    final parts = path
        .split(RegExp(r'[._\s]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    return [
      for (var i = 0; i < parts.length; i++)
        if (i == 0 || parts[i] != parts[i - 1])
          parts[i][0].toUpperCase() + parts[i].substring(1),
    ].join(' ');
  }

  void visit(dynamic value, [String path = '']) {
    if (value is String && value.trim().isNotEmpty) {
      messages.add(
        path.isEmpty ? value.trim() : '${label(path)}: ${value.trim()}',
      );
    } else if (value is List) {
      for (final item in value) {
        visit(item, path);
      }
    } else if (value is Map) {
      if (value['detail'] is String) {
        final field = value['attr'] is String ? value['attr'] as String : path;
        visit(value['detail'], wrappers.contains(field) ? '' : field);
        return;
      }
      value.forEach((key, item) {
        if (metadata.contains(key)) return;
        visit(
          item,
          wrappers.contains(key)
              ? path
              : [path, key.toString()].where((p) => p.isNotEmpty).join('.'),
        );
      });
    }
  }

  visit(errorData);
  return messages.toList();
}
