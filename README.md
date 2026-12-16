# Arbor Flutter

Cross-platform Flutter GUI client for [Arbor](https://github.com/mantth/arbor).

Connects explicitly to any running Arbor server via URL + Bearer Token — no bundled backend required.

## Features

- **Explicit Multi-Server Connection**: Save, test (`/api/v1/health` + `/api/v1/me`), and switch between multiple Arbor servers.
- **Responsive Workspace**: Persistent split-view sidebar on desktop/tablet (`>= 840px`) and drawer navigation on mobile.
- **Multi-Session DMs & Groups**: Supports creating, switching, and removing (Arbor-side only) multiple sessions per Agent DM and per Chat Group, with collapsible sub-menus when more than one session exists.
- **Per-Channel Session Reset**: Top-right Session Settings modal next to the message kind filter to reset individual agent sessions.
- **Real-time Updates**: Auto-reconnecting WebSocket (`/api/v1/ws`) for live messages, approvals, and agent run logs.
- **Approvals & Runs**: Review pending approval requests and inspect agent run logs.
- **Themes & i18n**: Light / Dark / System theme and Chinese / English UI.

## Quick Start

```bash
flutter pub get
flutter run
```

To verify static analysis and tests:

```bash
flutter analyze
flutter test
```
