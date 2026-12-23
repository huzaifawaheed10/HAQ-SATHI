import 'dart:io';

/// How long the app waits for the server before it says that there was no
/// answer.
const requestLimit = Duration(seconds: 15);

/// Stops an attempt to connect after [requestLimit]. The limit of a request
/// only works once its connection is open; without this one, a screen waits
/// on a weak signal for as long as the phone keeps trying, about two minutes.
final class ConnectionLimit extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)..connectionTimeout = requestLimit;
}
