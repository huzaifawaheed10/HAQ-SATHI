/// Wraps [text] in a Unicode first-strong isolate, so that it keeps its own
/// reading order inside a line of the other language. Without one, a phone
/// number or a date that follows Urdu words is drawn back to front.
String isolated(String text) => '\u2068$text\u2069';

/// [isolated] for text a person wrote. It can have several lines, and an
/// isolate ends with its line.
String isolatedLines(String text) =>
    isolated(text.replaceAll('\n', '\u2069\n\u2068'));
