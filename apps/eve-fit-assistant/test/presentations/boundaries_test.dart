@TestOn("vm")
library;

import "dart:io";

import "package:flutter_test/flutter_test.dart";
import "package:path/path.dart" as p;

// Only composition, persisted preferences and the choice UI know about modes.
const _composition = {"pages/view.dart", "pages/router.dart"};
const _choice = {
  ..._composition,
  "storage/setting/setting.dart",
  "features/welcome/presentation_step.dart",
  "features/welcome/welcome_gate.dart",
  "pages/setting/app-settings/workspace.dart",
};

void main() {
  test("presentations are independent and shared code is mode-neutral", () {
    final violations = <String>[];
    final directives = RegExp(r'''(?:import|export|part)\s+["']([^"']+)["']''');
    final mode = RegExp(r"\bAppPresentation\b|\.\s*presentation\b");
    final root = Directory("lib");
    for (final file in root.listSync(recursive: true).whereType<File>()) {
      final path = p.posix.joinAll(p.split(p.relative(file.path, from: root.path)));
      if (!path.endsWith(".dart") ||
          path.endsWith(".g.dart") ||
          path.endsWith(".gr.dart") ||
          path.endsWith(".freezed.dart") ||
          path.startsWith("native/") ||
          path.startsWith("data/l10n/")) {
        continue;
      }
      final source = file.readAsStringSync();
      if (!_choice.contains(path) && mode.hasMatch(source)) {
        violations.add("$path: move presentation selection to the composition root");
      }
      if (_composition.contains(path)) continue;

      final uri = Uri.parse("package:eve_fit_assistant/$path");
      for (final match in directives.allMatches(source)) {
        final target = uri.resolve(match[1]!).pathSegments;
        if (target.length < 3 || target[0] != "eve_fit_assistant" || target[1] != "presentations") {
          continue;
        }
        if (!path.startsWith("presentations/${target[2]}/")) {
          violations.add("$path must not depend on ${match[1]}");
        }
      }
    }
    expect(violations, isEmpty);
  });
}
