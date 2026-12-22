/// Just enough of the KiCad `.kicad_pcb` format to find where parts sit.
library;

class Footprint {
  const Footprint(this.reference, this.value, this.x, this.y, this.layer);

  final String reference, value, layer;

  /// Board coordinates in mm. KiCad's y axis points down.
  final double x, y;
}

/// All footprints of a board, in file order. Throws [FormatException] if
/// [source] is not a KiCad board.
List<Footprint> readFootprints(String source) {
  final root = _parse(source);
  if (root.isEmpty || root.first != 'kicad_pcb') {
    throw const FormatException('Not a KiCad board file');
  }
  final found = <Footprint>[];
  for (final node in root.whereType<List>()) {
    if (node.isEmpty || node.first != 'footprint') continue;
    String? reference, layer;
    var value = '';
    double? x, y;
    for (final child in node.whereType<List>()) {
      if (child.length < 2) continue;
      switch (child.first) {
        case 'layer':
          layer = child[1] as String;
        case 'at' when child.length >= 3:
          x = double.tryParse(child[1] as String);
          y = double.tryParse(child[2] as String);
        case 'property' when child.length >= 3:
          if (child[1] == 'Reference') reference = child[2] as String;
          if (child[1] == 'Value') value = child[2] as String;
      }
    }
    if (reference != null && layer != null && x != null && y != null) {
      found.add(Footprint(reference, value, x, y, layer));
    }
  }
  return found;
}

/// Parses one s-expression into nested lists of strings. Iterative, so a
/// hostile file cannot overflow the stack.
List<Object> _parse(String s) {
  final stack = <List<Object>>[<Object>[]];
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == '(') {
      stack.add(<Object>[]);
      i++;
    } else if (c == ')') {
      if (stack.length < 2) throw const FormatException('Unbalanced ")"');
      final done = stack.removeLast();
      stack.last.add(done);
      i++;
    } else if (c == '"') {
      final text = StringBuffer();
      i++;
      while (i < s.length && s[i] != '"') {
        if (s[i] == r'\' && i + 1 < s.length) i++;
        text.write(s[i++]);
      }
      if (i >= s.length) throw const FormatException('Unterminated string');
      stack.last.add(text.toString());
      i++;
    } else if (c.trim().isEmpty) {
      i++;
    } else {
      var end = i;
      while (end < s.length && !'() \t\r\n"'.contains(s[end])) {
        end++;
      }
      stack.last.add(s.substring(i, end));
      i = end;
    }
  }
  if (stack.length != 1 || stack.first.length != 1) {
    throw const FormatException('Unbalanced "("');
  }
  final root = stack.first.first;
  if (root is! List<Object>) throw const FormatException('Not a list');
  return root;
}
