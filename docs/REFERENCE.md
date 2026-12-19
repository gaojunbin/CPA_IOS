# Feature and integration reference

[Project overview](../README.md) · [Development](DEVELOPMENT.md)

## Dashboard and refresh behavior

- Connect to one or more CLIProxyAPI services, each with its own management URL and key, and switch between them instantly from the dashboard title's dropdown (see [Multiple Services](#multiple-services)).
- Preview the finished dashboard with bundled demo data before saving any credentials, or reopen the demo from Settings later.
- Demo mode covers Codex, Claude, Antigravity, Kimi, Grok, and a disabled Gemini account.
- Demo account detail includes bundled model metadata and runtime badges, so review can inspect model status without a live server.
- Show healthy/total account status as the headline signal, matching macOS without treating low remaining quota as a connection failure.
- Show provider-specific equal-weight quota averages for Codex and Claude 5h/7d, Antigravity Gemini and Claude/GPT 5h/7d, Grok weekly/monthly credits, Devin daily/weekly, Copilot premium requests, and Google AI Ultra monthly quota.
- Open a phone-adapted **Model Pool** screen with channel grouping, credential coverage, descriptions, context/output limits, modalities, web-search, and thinking capabilities.
- Open a phone-adapted **Upstream Model Routing** screen with strategy, force-prefix policy, config/OAuth routes, route pools, priorities, exclusions, sanitized endpoints, and per-account overrides.
- Open a phone-adapted **API Keys** screen that lists the service's proxy API keys masked, copies full values on demand, adds typed keys, generates-and-copies a strong random key in one tap, and deletes keys behind a confirmation dialog.
- Treat the routing screen as configuration inventory rather than proof that every configured route is currently live.
- Pin low-quota, cooling, and error accounts near the top of the dashboard.
- Use one configurable attention threshold for optional low-quota local alerts.
- Sort local alert candidates with that same threshold.
- Fetch per-account quota windows through `/v8/management/requests/api-call`.
- Refresh one account directly from its detail screen and see when live quota was last synced.
- Apply account detail refresh results back to the dashboard list immediately.
- Load account-detail live quota and model metadata independently so slow quota providers do not block model status visibility.
- Group accounts by provider, matching the macOS status popover structure.
- Load the account list first, then sync live quota progressively with bounded concurrency.
- Keep the last live quota visible while a new refresh is syncing.
- Keep existing dashboard data when only refresh or alert settings change.
- Show quota reset timing directly in account rows when the upstream provider returns it.
- Display reset countdowns and provider quota windows with localized Chinese timing text.
- Show provider-level 5h/7d averages and lowest remaining quota in each provider section header.
- Render each channel's quota from live upstream payloads: Codex rolling/monthly/code-review/reset-credit windows, Antigravity groups/buckets plus subscription credits with a legacy model fallback, Claude usage/profile, Kimi usage, Meta Muse quota, and Grok weekly/product/monthly/PAYG windows.
- Coalesce refresh triggers so manual refresh, foreground resume, and timer refresh do not stack duplicate sync jobs.
- Show compact localized connection and network errors for unreachable servers.
- Surface provider runtime status, model cooldowns, recent request activity, and account metadata in account detail.
- Mark available models with runtime status badges in account detail, with abnormal or limited models sorted first.
- Treat account-level backend `last_error` values as attention-worthy runtime errors.
- Mark management keys, server hosts, dashboard account identifiers, project IDs, and account-detail identifiers as privacy-sensitive in SwiftUI.
- Copy a support diagnostics report from Settings without including the management key.
- Show notification delivery and badge availability in Settings and support diagnostics.
- Show backend refresh schedule and Codex subscription dates in account detail when CLIProxyAPI returns them.
- Auto-refresh in the foreground with a configurable interval.
- Optionally send local notifications when refreshed accounts are low, cooling, or failing.
- When low-quota alerts are enabled, register Background App Refresh so iOS can opportunistically refresh quota and generate local alerts while the app is not foregrounded.
- Open the dashboard when a low-quota local notification is tapped.

## Account authorization and current providers

Open the dashboard menu and choose **新增账号**. Both native clients support Codex, Claude, Antigravity, Grok/xAI, Kimi, Kimi.ai, Devin, Meta, GitHub Copilot, and Google AI Ultra. Open or share the browser link. Redirect providers require the complete loopback callback URL. Devin uses the actual server port at `http://127.0.0.1:<port>/callback`. Device providers such as Copilot show any required user code and complete through polling. Closing the sheet cancels the pending session. The app verifies callback state and only reports success after the server confirms credential persistence.

- Devin reads daily and weekly balances from `GetUserStatus` through `/v8/management/requests/api-call`. When live usage is unavailable, the app can display the gateway's last quota observation with its original timestamp. Expired windows stay unknown. Observed balances do not set scheduler cooldowns.
- GitHub Copilot shows premium requests for file-backed credentials. The built-in query skips runtime-only credentials and accounts assigned to a quota plugin.
- Google AI Ultra uses the server's `oauth.providers.google-ultra.client-version` for its monthly quota request. A valid reset time confirms zero remaining when the response omits the percentage.
- Meta reads usage with the persisted `dca:` token and keeps only plan, rolling-window, and weekly usage. Missing usage stays unknown.
- Kimi.ai uses its own coding API domain. Kimi plan lookup is optional, so a missing profile leaves usage visible.

## Multiple Services

The app can monitor multiple CLIProxyAPI services ("号池" / pools) and switch between them instantly. Services are fully independent and never share data.

- The dashboard title is a dropdown switcher: tap the current service name to pick another service, or open **管理服务 (Manage services)**.
- Add, edit, reorder, and delete services in **服务与设置 (Settings)**. Each service keeps its own server URL, management key, refresh interval, and low-quota alert settings.
- Each service's management key is stored separately in the Keychain, keyed per service.
- Switching shows the selected service's last-loaded data instantly, then refreshes live in the background.
- Low-quota background alerts and the app icon badge track the currently selected service only; switching resets the local alert throttle so the new service starts clean.
- Upgrading from a single-connection build automatically migrates your existing connection into the first service.

## Backend Requirements

- CLIProxyAPI v8.0.0 or later is required. Credentials, live quota calls, OAuth, and model definitions use `/v8/management`. Grouped configuration and client keys use `/v8/management/config`.
- CLIProxyAPI management routes must be enabled.
- Remote access must be allowed when connecting from iPhone:
  - `management.allow-remote: true` (legacy layout: `remote-management.allow-remote`)
  - `management.secret-key` configured (legacy layout: `remote-management.secret-key`), or `MANAGEMENT_PASSWORD` set
- The app sends `Authorization: Bearer <management-key>`.
- Management requests use an ephemeral URLSession with no persistent URL cache or cookie storage, plus explicit no-store request headers.
- Live quota requires `/v8/management/requests/api-call`. Provider support depends on the gateway version and account type.
- Model and routing insights read `/v8/management/credentials/models`, `/v8/management/routing/model-definitions/:channel`, and overrides from file-backed credentials. The app reads `api-keys/<provider>`, `oauth/model-alias`, `oauth/excluded-models`, and `routing` under `/v8/management/config`.
- The app reads `/v8/management/config/access/api-keys` and sends `If-Match` with the current `ETag` when updating the list. If another editor changes the configuration, reload the keys before retrying. Early v8 servers without an `ETag` use single-key `PATCH` and `DELETE` requests to `/v0/management/api-keys`. Generated keys use `SecRandomCopyBytes` and are placed on the pasteboard only by an explicit user action.
- Use HTTPS for internet-facing servers. The app rejects public `http://` URLs; HTTP is accepted only for localhost, private IP, link-local, single-label LAN names, and `.local`/`.lan`/`.home.arpa` LAN endpoints.

The app accepts a server origin such as `https://cpa.example.com`, a copied panel URL such as `https://cpa.example.com/management.html#/quota`, or a copied management API URL such as `https://cpa.example.com/v8/management/credentials`.

## Storage and notification behavior

The app stores each service's management key in Keychain (keyed per service) and keeps the service list and current selection in `UserDefaults`.
The demo dashboard is non-persistent, can be opened from first setup or Settings, and does not save a server URL or management key.
Low-quota notifications are local device notifications and are only enabled after the user grants notification permission in Settings.
The first connection setup does not inherit stale alert defaults; low-quota alerts must be enabled from Settings after a connection exists.
Background App Refresh is scheduled only while a saved connection has low-quota alerts enabled. iOS controls exact timing, so foreground refresh remains the deterministic update path.
Settings shows the current local notification delivery state and the iOS Background App Refresh status when low-quota alerts are enabled, and diagnostics include notification authorization, alert presentation, badge availability, and Background App Refresh status for support.
Notification banners hide account names and server names by default; users can opt in to detailed notification text. Turning low-quota alerts off also turns detailed notification text off.
Tapping a low-quota notification opens CPA Panel to the dashboard.
If notification permission is denied while saving Settings, the app keeps the verified connection and refresh settings but leaves low-quota notifications disabled.
If the user turns off notification banners/alerts in iOS Settings, CPA Panel treats low-quota alerts as unavailable even if the app still has general notification authorization.
The notification recovery button opens the iOS notification settings page when available, with the app settings page as a fallback.
When low-quota notifications are enabled and notification permission is available, foreground refreshes also update the local app icon badge to the current number of accounts that need attention if the app badge setting is enabled. Disabling alerts, clearing all candidates, removing the connection, or revoking notification permission clears the local badge and pending CPA alert notifications.
If notification alerts remain allowed but the app badge setting is disabled, CPA Panel keeps local alerts available but clears and omits badge counts on launch, foreground resume, and Settings open.
If notification permission is revoked outside the app, CPA Panel turns low-quota alerts off the next time the app launches, returns to the foreground, or opens Settings.
When all attention candidates clear, or when the saved server/key/alert settings change, the app also resets its local alert throttle so later relevant alerts are not suppressed as duplicates from an older monitoring scope.
