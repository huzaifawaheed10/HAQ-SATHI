---
name: flutter-clean-arch
description: Apply feature-first clean architecture in HaqSathi using Flutter, Riverpod,
  GoRouter and Supabase. Use for feature scaffolding, repositories, domain logic and
  architecture decisions.
---

# HaqSathi clean architecture

Read root AGENTS.md and the approved ARCHITECTURE.md and SUPABASE.md (root or docs/) before implementation. These project documents take precedence over generic examples.

Use feature-first presentation, domain and data layers. Domain is pure Dart; data implements repository contracts; presentation uses domain operations. Use Riverpod for state and dependency injection if approved in the project architecture; do not add GetIt or another state manager by default. Use Supabase Flutter SDK for Auth, PostgreSQL queries and RPC; do not add Dio for Supabase.

Read [architecture-guide.md](architecture-guide.md) for layer rules, [conventions.md](conventions.md) for conventions, and [feature-scaffold.md](feature-scaffold.md) for a practical scaffold. Create only layers and abstractions the feature actually needs.

Follow the final HTML design, protect private legal data, enforce authorization in RLS, and use reviewed content only for public legal guidance. Run formatting, analysis and relevant tests; report actual results.
