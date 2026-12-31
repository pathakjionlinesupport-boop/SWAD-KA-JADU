# SWAD KA JADU — Project Structure

This Flutter project uses a simple, expandable structure. This is the only Dart source root: `lib/`. Never create `lib/lib/`.

## Shared app code
- `lib/main.dart` — application entry point.
- `lib/theme/` — app colors and ThemeData.
- `lib/screens/` — complete app screens.
- `lib/widgets/` — reusable UI components.
- `lib/models/` — shared data models.
- `lib/services/` — technical integrations and services.
- `lib/repositories/` — data access and coordination.
- `lib/providers/` — shared state management, when needed.
- `lib/constants/` — fixed app-wide values.
- `lib/utils/` — reusable helper functions.
- `lib/routes/` — navigation configuration.
- `lib/features/` — code belonging to a specific feature.

## Feature areas prepared
- `lib/features/menu/` — menu screens, widgets and models.
- `lib/features/cart/` — cart screens, widgets and models.
- `lib/features/orders/` — order screens, widgets and models.
- `lib/features/profile/` — profile screens, widgets and models.

## Supporting folders
- `assets/images/`, `assets/icons/`, `assets/fonts/` — app assets.
- `test/` — automated tests.
- `docs/` — project documentation.

## Safe-change rules
1. Reuse these folders when adding features; create a new feature folder only when needed.
2. Do not delete or rename existing files until their contents and imports are checked.
3. Keep dependencies minimal and add them only when a feature requires them.
4. Verify imports and run the build after a complete, related set of changes.
