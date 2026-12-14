# Architecture guide

## Domain
Pure Dart immutable entities, repository interfaces, business rules and use cases where they add value. No Flutter or Supabase imports.

## Data
Implement contracts with Supabase data sources and bundled/local content. Map DTOs with fromJson/toJson/toEntity where useful; handle AuthException, PostgrestException and network failures without leaking sensitive data.

## Presentation
Screens and widgets consume Riverpod state if approved; controllers call domain operations. Keep loading, empty, error and offline states explicit. GoRouter handles role-based navigation; RLS is the actual authorization boundary.

## Data flow
UI -> controller -> domain operation -> repository interface -> implementation -> Supabase/local source. Return typed results. Wire dependencies at the composition root.

Separate private case notes and fees from shared case data. Use transaction/RPC for protected multi-record transitions as specified in SUPABASE.md. Never store citizen GPS or client-side privileged keys.
