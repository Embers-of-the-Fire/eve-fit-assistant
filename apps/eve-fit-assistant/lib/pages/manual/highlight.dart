import "package:eve_fit_assistant/features/manual/manual.dart";
import "package:flutter/material.dart";

TextSpan highlightedManualText(String text, List<MatchRange> ranges, TextStyle? highlightStyle) {
  if (ranges.isEmpty) return TextSpan(text: text);
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final range in ranges) {
    if (range.start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, range.start)));
    }
    spans.add(TextSpan(text: text.substring(range.start, range.end), style: highlightStyle));
    cursor = range.end;
  }
  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor)));
  }
  return TextSpan(children: spans);
}
