# Repository Guidelines

## Project Structure & Module Organization

This is a SwiftPM macOS 14+ menu-bar application.

- `Sources/APIUsageBar/App/`: app entry point and scene configuration.
- `Sources/APIUsageBar/Models/`: provider-independent configuration and usage data.
- `Sources/APIUsageBar/Providers/`: provider adapters such as `ExaProvider.swift`.
- `Sources/APIUsageBar/Services/`: Keychain, HTTP, and notification integrations.
- `Sources/APIUsageBar/Stores/`: application state and persistence.
- `Sources/APIUsageBar/Views/`: SwiftUI menu popover and Settings UI.
- `Sources/APIUsageBar/Support/`: shared calculations and utilities.
- `Tests/ModelChecks/`: dependency-free checks for billing and quota logic.
- `script/`: repeatable build, launch, and model-check commands.

Keep provider-specific request and response handling inside `Providers/`. Shared
views should consume `UsageSnapshot` and `ProviderConfiguration`.

## Build, Test, and Development Commands

```sh
swift build --disable-sandbox
```

Builds the executable with SwiftPM. If the default SDK is incompatible, use the
SDK selection already configured by the project scripts.

```sh
./script/run_model_checks.sh
./script/build_and_run.sh
./script/build_and_run.sh --verify
```

The first command validates cycle, forecast, and constraint calculations. The
second builds a local `.app` bundle and launches it. `--verify` also checks that
the process starts. Other supported modes are `--debug`, `--logs`, and
`--telemetry`.

## Coding Style & Naming Conventions

Use four-space indentation and standard Swift API naming. Types use
`UpperCamelCase`; functions, variables, and enum cases use `lowerCamelCase`.
Name files after their primary type, for example `NotificationService.swift`.

Prefer small SwiftUI views, immutable value models, explicit dependency
boundaries, and `async` APIs for network work. Avoid force casts and force
unwraps except for static URLs or invariants that cannot fail.

## Testing Guidelines

Add model checks for changes to quota selection, billing cycles, reset dates, or
forecasting. Place checks in `Tests/ModelChecks/main.swift` and give each check a
descriptive name such as `checkConfiguredResetDay`.

Provider changes should also be verified with representative decoded payloads
when practical. Never use production API keys in tests or fixtures.

## Commit & Pull Request Guidelines

No established Git history is available yet. Use concise imperative commits,
preferably Conventional Commits, such as `feat: add provider quota metrics` or
`fix: preserve cached usage after refresh failure`.

Pull requests should describe behavior changes, verification commands, and any
provider API assumptions. Include screenshots for menu or Settings changes and
link relevant provider documentation or issues.

## Security & Configuration

Store API keys only through `KeychainStore`; never persist them in
`UserDefaults`, source files, logs, fixtures, or screenshots. Keep network
requests timeout-bounded and avoid logging response bodies that may contain
account information.
