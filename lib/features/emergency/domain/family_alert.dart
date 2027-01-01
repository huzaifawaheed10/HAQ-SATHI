/// Builds the family alert text. The location is added only when allowed.
String familyAlertText(
  String message, {
  required String locationLabel,
  ({double latitude, double longitude})? location,
}) => location == null
    ? message
    : '$message\n$locationLabel: https://maps.google.com/?q='
          '${location.latitude.toStringAsFixed(5)},'
          '${location.longitude.toStringAsFixed(5)}';

bool isPlausiblePhone(String input) =>
    RegExp(r'^\+?[0-9][0-9 \-]{5,18}$').hasMatch(input.trim());
