# API Usage Bar

A lightweight macOS menu-bar app that tracks API quotas, reset dates, and projected exhaustion across multiple developer tools.

## App Requirements

- Run as a menu-bar-only app on macOS 14 or later, without a Dock icon or main window.
- Support Exa and Browserbase in V1, with an architecture that makes adding providers straightforward.
- Accept provider API credentials and store secrets only in macOS Keychain.
- Poll each enabled provider at a configurable interval, defaulting to every six hours.
- Display usage in each provider's native units, including operations, USD, browser minutes, and proxy bytes.
- Compare current usage against editable monthly quotas.
- Default to calendar-month resets while allowing a billing-cycle day from 1 through 28.
- Show the most constrained provider and its percentage directly in the menu bar.
- Estimate when a quota may run out using the average usage rate in the current cycle.
- Provide configurable usage-threshold and projected-exhaustion notifications that can be disabled.
- Preserve the latest successful snapshot and clearly indicate refresh errors or stale data.

## Design Choices

- **Native SwiftUI and SwiftPM:** keeps the app small, responsive, and aligned with macOS conventions.
- **Provider adapters:** authentication, requests, and response parsing live in isolated provider implementations. Shared views consume normalized usage snapshots.
- **Local-first storage:** API keys use Keychain; configuration and cached snapshots use `UserDefaults`. No external account or backend is required.
- **Low-resource polling:** the app uses a single lightweight task while running and refreshes only providers that are due.
- **Editable defaults:** public free-tier limits seed new configurations where unambiguous, but remain user-controlled because usage APIs do not expose authoritative plan limits.
- **Simple forecasting:** projections are directional estimates, not billing guarantees.

## Product Taste

- Quiet, compact, and useful at a glance.
- Native macOS controls, semantic colors, and automatic light/dark appearance.
- Dense enough to compare providers without turning the popover into a dashboard.
- Clear hierarchy: quota status first, reset and forecast second, diagnostics last.
- Minimal setup and no unnecessary accounts, background daemons, exports, or configuration complexity.
- Provider terminology and units remain intact instead of forcing every service into a generic “calls” model.

## Provider Notes

- Exa requires a team service API key and the ID of the API key being measured.
- Browserbase requires an API key and project ID.
- A quota of zero disables utilization and forecasting for that metric.

## Development

```sh
./script/run_model_checks.sh
./script/build_and_run.sh --verify
```

The installed Swift compiler and macOS SDK must use compatible toolchain versions.
