---
name: flutter-add-integration-test
description: Write and run Flutter integration_test flows on a test device or local
  backend. Use for end-to-end verification and regression tests.
---

# Flutter integration testing

Use the Flutter SDK integration_test and flutter_test packages. Add missing SDK dev dependencies via pubspec.yaml (do not duplicate keys). Use IntegrationTestWidgetsFlutterBinding.ensureInitialized() in integration_test/*_test.dart and stable ValueKeys on critical controls. Do not enable Flutter Driver extensions in production main.dart.

Exercise the real app flow using a dedicated test entry point or injectable dependencies. Use a local or isolated Supabase test project and synthetic accounts; never mutate production legal records or use real citizen data. Test citizen request, lawyer acceptance, shared case access, denied access, offline rights and Urdu navigation as applicable. Backend RLS tests are separate from UI tests.

Use WidgetTester tap, enterText, scrollUntilVisible and bounded pump calls. Avoid pumpAndSettle for continuous animations. Optional MCP UI tools may assist exploration only if available; otherwise use CLI and test APIs.

Run `flutter devices`, then `flutter test integration_test/app_test.dart -d DEVICE_ID` with the actual device ID. Use flutter drive with a dedicated host driver only if profiling or target tooling requires it. Record actual results and any device or backend blockers.
