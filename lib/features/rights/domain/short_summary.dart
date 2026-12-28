/// The first sentences of [text], as many as [limit] letters hold, and always
/// at least one. All of them when they fit.
String shortSummary(String text, {int limit = 280}) {
  if (text.length <= limit) return text;
  var end = 0;
  // A sentence ends with its mark and a space. "Rs.1.5" goes on.
  for (final mark in RegExp(r'[.!?۔؟](?=\s|$)').allMatches(text)) {
    if (end > 0 && mark.end > limit) break;
    end = mark.end;
    if (end > limit) break;
  }
  return end == 0 ? text : text.substring(0, end);
}
