# Feature scaffold

1. Read the PRD, relevant flows, tasks and approved architecture/backend specs.
2. Create only needed directories under lib/features/<feature>/: domain/entities, domain/repositories, domain/usecases, data/models, data/datasources, data/repositories, presentation/providers, presentation/screens, presentation/widgets.
3. Define immutable domain entities and repository contracts first; add pure business logic tests.
4. Implement data adapters using Supabase Flutter SDK or bundled/local data. Map errors and never expose sensitive records. Add migration and RLS tests if backend changes are required.
5. Wire repository and controller through approved Riverpod providers; avoid unnecessary pass-through classes.
6. Implement localized screens following the final HTML, add GoRouter routes and role guards. Cover loading, empty, error and offline states.
7. Add widget and integration tests for the relevant flow. Run dart format on changed Dart files, flutter analyze, flutter test and target build/device checks when available. Record actual outcomes in TASKS.md.
