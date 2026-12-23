import 'package:dart_eval/dart_eval.dart';
import 'package:dart_eval/dart_eval_bridge.dart';

/// Compiles backend yoga Dart once; per-frame work is only [callMain].
abstract final class YogaEvalRuntime {
  static Runtime? _runtime;
  static String _cachedSource = '';

  static bool get isReady => _runtime != null && _cachedSource.isNotEmpty;

  static void invalidate() {
    _runtime = null;
    _cachedSource = '';
  }

  /// Returns false when [source] is empty or compile fails.
  static bool ensureCompiled(String source) {
    final trimmed = source.trim();
    if (trimmed.isEmpty) {
      invalidate();
      return false;
    }
    if (_runtime != null && _cachedSource == trimmed) return true;

    try {
      final compiler = Compiler();
      final program = compiler.compile({
        'default': {'main.dart': trimmed},
      });
      _runtime = Runtime.ofProgram(program);
      _cachedSource = trimmed;
      return true;
    } catch (_) {
      invalidate();
      rethrow;
    }
  }

  static dynamic callMain(List<dynamic> args) {
    final rt = _runtime;
    if (rt == null) return null;
    rt.args = args;
    final result = rt.executeLib('package:default/main.dart', 'main');
    if (result is $Value) return result.$reified;
    return result;
  }
}