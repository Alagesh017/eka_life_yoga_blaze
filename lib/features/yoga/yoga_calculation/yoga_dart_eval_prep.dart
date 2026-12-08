/// Makes server / dashboard Dart compile under [dart_eval] (sequence dispatcher).
class YogaDartEvalPrep {
  static String prepare(String raw) {
    var code = raw.trim();
    if (code.isEmpty) return code;

    code = _rewriteAllSwitchesOnStep(code);
    code = _rewriteSequenceCurAccBlock(code);

    final totalMatch =
        RegExp(r'const\s+int\s+totalSteps\s*=\s*(\d+)\s*;').firstMatch(code);
    if (totalMatch == null) return code;

    final totalLiteral = totalMatch.group(1)!;
    final alreadyHasStepNameFn = _hasTopLevelFunction(code, '_sequenceStepName');
    final namesMatch = RegExp(
      r'const\s+List<String>\s+stepNames\s*=\s*\[(.*?)\]\s*;',
      dotAll: true,
    ).firstMatch(code);

    final stepNames = <String>[];
    if (namesMatch != null) {
      final inner = namesMatch.group(1) ?? '';
      final quoted = RegExp(r'"((?:\\.|[^"\\])*)"');
      for (final m in quoted.allMatches(inner)) {
        stepNames.add(m.group(1)!.replaceAll(r'\"', '"'));
      }
    }

    code = code.replaceFirst(
      RegExp(r'const\s+int\s+totalSteps\s*=\s*\d+\s*;'),
      '',
    );
    code = code.replaceFirst(
      RegExp(r'const\s+List<String>\s+stepNames\s*=\s*\[.*?\]\s*;', dotAll: true),
      '',
    );

    if (!alreadyHasStepNameFn) {
      final nameHelper = _buildStepNameHelper(stepNames);
      code = _injectBeforeDispatcherMain(code, nameHelper);
    }

    code = code.replaceAll('stepNames[step]', '_sequenceStepName(step)');
    code = code.replaceAllMapped(
      RegExp(r'\btotalSteps\b'),
      (_) => totalLiteral,
    );

    return _rewriteAllSwitchesOnStep(_rewriteSequenceCurAccBlock(code));
  }

  static bool _hasTopLevelFunction(String code, String name) {
    return RegExp('(?:String|int|bool|void|Map<[^>]+>)\\s+$name\\s*\\(')
        .hasMatch(code);
  }

  /// dart_eval poisons `step` for `==` after `if (step == N) curAcc = aN`.
  /// Replace that block with a small helper (same pattern as the generator).
  static String _rewriteSequenceCurAccBlock(String code) {
    final blockRe = RegExp(
      r'int curAcc = 0;\s*((?:if \(step == \d+\) curAcc = a\d+;\s*)+)',
      multiLine: true,
    );
    final match = blockRe.firstMatch(code);
    if (match == null) return code;

    final branches = RegExp(r'if \(step == (\d+)\) curAcc = (a\d+);')
        .allMatches(match.group(1)!)
        .toList();
    if (branches.isEmpty) return code;

    final accNames = <String>[];
    final helperLines = <String>[];
    for (final m in branches) {
      final acc = m.group(2)!;
      if (!accNames.contains(acc)) accNames.add(acc);
      helperLines.add('  if (step == ${m.group(1)}) return $acc;');
    }

    final args = accNames.join(', ');
    final helper = '''
int _sequenceCurAcc(int step, $args) {
${helperLines.join('\n')}
  return 0;
}
''';

    final replacement = 'int curAcc = _sequenceCurAcc(step, $args);';
    if (code.contains('_sequenceCurAcc(')) {
      return code.replaceFirst(blockRe, replacement);
    }

    return _injectBeforeDispatcherMain(
      code.replaceFirst(blockRe, replacement),
      helper.trim(),
    );
  }

  static const _dispatcherMain = 'Map<String, dynamic> main(';

  /// Sequence dispatcher is always the last top-level `main(` in the file.
  static String _injectBeforeDispatcherMain(String code, String snippet) {
    final idx = code.lastIndexOf(_dispatcherMain);
    if (idx < 0) return code;
    return '${code.substring(0, idx)}$snippet\n\n${code.substring(idx)}';
  }

  /// dart_eval cannot compile `switch` — rewrite every `switch (step)` block.
  static String _rewriteAllSwitchesOnStep(String code) {
    var out = code;
    while (out.contains('switch (step)')) {
      final next = _rewriteNextSwitchOnStep(out);
      if (next == out) break;
      out = next;
    }
    return out;
  }

  static String _rewriteNextSwitchOnStep(String code) {
    final switchMatch = RegExp(r'switch\s*\(\s*step\s*\)\s*\{').firstMatch(code);
    if (switchMatch == null) return code;

    final braceStart = code.indexOf('{', switchMatch.start);
    final switchBlock = _readBalancedBrace(code, braceStart);
    if (switchBlock == null) return code;

    final switchInner = switchBlock.substring(1, switchBlock.length - 1);
    final isDispatcher = RegExp(r'step\d+Main\s*\(').hasMatch(switchInner) ||
        switchInner.contains('result =');

    final replacement = isDispatcher
        ? _dispatcherIfElseFromSwitchInner(switchInner)
        : _stepNameIfElseFromSwitchInner(switchInner);

    if (replacement == null) return code;

    return code.replaceRange(
      switchMatch.start,
      braceStart + switchBlock.length,
      replacement,
    );
  }

  static String? _stepNameIfElseFromSwitchInner(String switchInner) {
    final lines = <String>[];
    final caseRe = RegExp(r'case\s+(\d+)\s*:\s*return\s+([^;]+);');
    for (final m in caseRe.allMatches(switchInner)) {
      lines.add('if (step == ${m.group(1)}) return ${m.group(2)!};');
    }
    final defaultRe = RegExp(r'default\s*:\s*return\s+([^;]+);');
    final def = defaultRe.firstMatch(switchInner);
    lines.add('return ${def?.group(1) ?? '""'};');
    return lines.join('\n  ');
  }

  static String? _dispatcherIfElseFromSwitchInner(String switchInner) {
    final branches = <String>[];
    final caseRe = RegExp(
      r'case\s+(\d+)\s*:\s*([\s\S]*?)(?=case\s+\d+\s*:|default\s*:|$)',
    );
    for (final m in caseRe.allMatches(switchInner)) {
      final step = m.group(1)!;
      final body = _stripBreak(m.group(2)!.trim());
      if (body.isEmpty) continue;
      branches.add('if (step == $step) {\n    $body\n  }');
    }

    String? defaultBody;
    final defaultRe = RegExp(r'default\s*:\s*([\s\S]*?)$');
    final def = defaultRe.firstMatch(switchInner);
    if (def != null) {
      defaultBody = _stripBreak(def.group(1)!.trim());
      if (defaultBody.isEmpty) defaultBody = null;
    }

    if (branches.isEmpty && defaultBody == null) return null;

    if (branches.isEmpty) return '{\n    $defaultBody\n  }';
    if (defaultBody == null) return branches.join(' else ');
    return '${branches.join(' else ')} else {\n    $defaultBody\n  }';
  }

  static String _stripBreak(String body) {
    return body
        .replaceAll(RegExp(r';\s*break\s*;'), ';')
        .replaceAll(RegExp(r'\bbreak\s*;'), '')
        .trim();
  }

  static String? _readBalancedBrace(String code, int openIndex) {
    if (openIndex < 0 || openIndex >= code.length || code[openIndex] != '{') {
      return null;
    }
    var depth = 0;
    for (var i = openIndex; i < code.length; i++) {
      final c = code[i];
      if (c == '{') {
        depth++;
      } else if (c == '}') {
        depth--;
        if (depth == 0) return code.substring(openIndex, i + 1);
      }
    }
    return null;
  }

  static String _buildStepNameHelper(List<String> names) {
    if (names.isEmpty) {
      return 'String _sequenceStepName(int step) => "";';
    }
    final buf = StringBuffer('String _sequenceStepName(int step) {\n');
    for (var i = 0; i < names.length; i++) {
      final escaped = names[i].replaceAll('\\', r'\\').replaceAll('"', r'\"');
      buf.writeln('  if (step == $i) return "$escaped";');
    }
    buf.writeln('  return "";');
    buf.writeln('}');
    return buf.toString();
  }
}
