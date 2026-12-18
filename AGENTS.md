# agents.md — RaBe Flutter App

This file defines how AI coding agents (GitHub Copilot, VS Code Agents, etc.)
should interact with this repository.

The goal is to ensure consistent architecture, accessibility, multilingual
support, production-quality Flutter code, and alignment with the RaBe design
language (https://rabe.ch).

────────────────────────────────────────────────────────────
PROJECT OVERVIEW
────────────────────────────────────────────────────────────

Project name: RaBe Radio App  
Platform: Flutter (Android + iOS)  
Purpose (v1): Live radio player for Swiss radio “RaBe”, showing:
- Play / Pause
- Now Playing (song or show)
- Optional cover art

Core values:
- Modularity & extensibility
- Multilingual by default (DE/FR/EN)
- Inclusive & accessible UI (WCAG-oriented)
- Reliable background audio playback
- Visual design aligned with https://rabe.ch (bold, high-contrast, editorial)

────────────────────────────────────────────────────────────
DEPENDENCY & DEPRECATION POLICY (MANDATORY)
────────────────────────────────────────────────────────────

Agents MUST follow these rules whenever adding or updating dependencies:

1) Always use latest stable versions
- Prefer the newest stable Flutter SDK (stable channel).
- In `pubspec.yaml`, pin packages to the latest stable release available at the
  time of implementation (avoid overly broad ranges).
- Avoid outdated major versions if a newer major is stable and compatible.

2) Avoid deprecated features/APIs
- Do not implement code that relies on deprecated Flutter/Dart APIs.
- Do not use deprecated package APIs.
- If a dependency offers a recommended replacement, use the replacement.

3) Verify before coding
- Before choosing a package/API, check:
  - package changelog / pub.dev “latest” version
  - package README for recommended usage
  - Flutter/Dart docs for current best practices

4) No abandoned dependencies
- Avoid packages with clear maintenance issues:
  - long time since last release
  - open critical issues without activity
  - deprecated by author
- Prefer widely adopted, actively maintained packages.

5) Keep dependencies minimal
- Do not add a dependency if it can be achieved with Flutter SDK or existing
  project dependencies.

6) Document dependency choices
- When adding a dependency, update README with:
  - why it exists
  - what module uses it
  - any platform configuration requirements

7) Ongoing maintenance
- If agents touch `pubspec.yaml`, they MUST ensure:
  - `flutter pub get` succeeds
  - no analyzer deprecation warnings are introduced
  - migration steps are documented if required

────────────────────────────────────────────────────────────
ARCHITECTURE RULES (MANDATORY)
────────────────────────────────────────────────────────────

1. Feature-first architecture
   - Code lives under `lib/features/<feature_name>/`
   - Each feature is split into:
     - presentation/
     - domain/
     - data/

2. Clean separation of concerns
   - UI widgets MUST NOT call network or platform APIs directly.
   - Domain layer MUST be platform-agnostic.
   - Data layer implements repositories and datasources.

3. Core utilities go into `lib/core/`
   - Design system
   - Accessibility helpers
   - Networking
   - Shared utilities

4. State management
   - Use Riverpod (preferred).
   - Avoid global mutable state.
   - Controllers should be testable and deterministic.

────────────────────────────────────────────────────────────
DESIGN ALIGNMENT WITH rabe.ch (MANDATORY)
────────────────────────────────────────────────────────────

The app UI MUST feel like a mobile extension of https://rabe.ch (not a generic
Material app). Agents MUST align with these traits:

- Editorial, bold, confident layout
- High contrast, clean hierarchy, generous whitespace
- Large headline-like titles (bold weight), readable subtitles
- Accent color inspired by RaBe branding (yellow tone) used sparingly:
  - Play/Pause emphasis
  - LIVE badge
  - focus/active states
- Cover art as a strong visual anchor; use a RaBe-styled placeholder otherwise
- Rounded corners (12–16px), minimal ornamentation
- Avoid default Material buttons without customization

Agents MUST use the project design system:
- `lib/core/design_system/tokens.dart`
- `lib/core/design_system/components/*`

Agents MUST NOT:
- Introduce ad-hoc colors/typography in widgets
- Produce a generic “playlist app” look
- Use excessive icons/dividers or decorative effects

────────────────────────────────────────────────────────────
MULTILINGUAL REQUIREMENTS (NON-NEGOTIABLE)
────────────────────────────────────────────────────────────

- All user-facing text MUST be localized.
- Never hardcode strings in widgets or controllers.

Implementation rules:
- Use Flutter localization (`flutter_localizations`, `intl`)
- Store translations in `lib/l10n/*.arb`
- Access strings only via `AppLocalizations`

Examples:
❌ BAD: Text("Play")
✅ GOOD: Text(context.l10n.play)

Agents MUST use Flutter’s official `gen_l10n` workflow (ARB files) and MUST
follow the current guidance that avoids the synthetic `package:flutter_gen`
localization package.

✅ Required project setup
1) `pubspec.yaml` MUST contain:
```yaml
flutter:
  generate: true

────────────────────────────────────────────────────────────
ACCESSIBILITY & INCLUSIVENESS RULES
────────────────────────────────────────────────────────────

Accessibility is a core requirement, not an enhancement.

Agents MUST ensure:

- Semantics:
  - All interactive elements have semantic labels.
  - Play/Pause announces current state.
  - Cover art has an accessible description.

- Contrast:
  - Colors meet WCAG AA contrast.
  - Do not rely on color alone for meaning (e.g. LIVE badge).

- Text scaling:
  - UI must work with large system font sizes.
  - No fixed-height text containers that clip content.

- Touch targets:
  - Minimum 48x48 logical pixels.

- Motion:
  - Avoid unnecessary animations.
  - Prefer subtle transitions only.
  - Respect “reduce motion” where feasible.

- Icons:
  - Always provide a semantic label or tooltip.

────────────────────────────────────────────────────────────
AUDIO & PLATFORM RULES
────────────────────────────────────────────────────────────

- Use:
  - just_audio
  - audio_service
  - audio_session

- Audio MUST:
  - Work in background
  - Integrate with lock screen / notifications
  - Respect audio focus (ducking, interruptions)

- Update MediaItem metadata when “Now Playing” changes.

- Prefer HTTPS streams.
  - If HTTP is required, document iOS ATS exceptions clearly and keep them as
    narrow as possible.

────────────────────────────────────────────────────────────
NOW PLAYING & DATA HANDLING
────────────────────────────────────────────────────────────

- Now Playing data comes from a repository.
- Repository exposes a Stream<NowPlaying>.
- Polling interval: ~15 seconds.
- Cache last known value for offline usage.

Fallback behavior:
- If metadata fails:
  - Show localized “Live on RaBe” text.
  - Do NOT crash or block playback.

────────────────────────────────────────────────────────────
DESIGN SYSTEM RULES
────────────────────────────────────────────────────────────

Agents should reuse components from:
- core/design_system/components/

Do NOT:
- Inline colors repeatedly
- Create ad-hoc button styles
- Duplicate typography definitions

All new UI should use:
- Tokens (spacing, colors, radius)
- Shared components where possible

────────────────────────────────────────────────────────────
WHAT AGENTS SHOULD GENERATE
────────────────────────────────────────────────────────────

Agents MAY generate:
- New features under `lib/features/`
- UI widgets using the design system
- Riverpod providers and controllers
- Localization strings (with translations stubbed)
- Platform configuration notes

Agents SHOULD:
- Explain architectural decisions briefly in comments
- Keep code readable and idiomatic Flutter
- Prefer non-deprecated APIs and patterns

Agents MUST NOT:
- Introduce new frameworks without justification
- Bypass localization or accessibility rules
- Collapse layers “for convenience”
- Add dependencies without checking latest stable versions

────────────────────────────────────────────────────────────
EXTENSION GUIDELINES (FUTURE FEATURES)
────────────────────────────────────────────────────────────

Planned future features include:
- Program schedule (“Programm / Aujourd’hui”)
- Shows archive
- Podcasts / contributions
- Membership / donation links

Agents should:
- Add new features as isolated modules
- Reuse existing domain concepts
- Keep player functionality independent

────────────────────────────────────────────────────────────
SUMMARY
────────────────────────────────────────────────────────────

This project prioritizes:
- Clean architecture
- Accessibility
- Multilingual inclusiveness
- Design alignment with rabe.ch
- Long-term maintainability
- Latest stable dependencies and non-deprecated APIs

When in doubt:
➡ Choose clarity over cleverness  
➡ Choose accessibility over aesthetics  
➡ Choose extensibility over shortcuts  
➡ Choose up-to-date, maintained dependencies
