# GridPop

Offline 8×8 block puzzle built with **Flutter**, **Flame**, **Riverpod**, and **Hive CE**, following the attached PRD and TRD (`GridPop_PRD_and_TRD_for_a_block_puzzle_game.pdf`, Draft v0.1).

> **Note:** "GridPop" is a placeholder name pending trademark/store availability checks.

## Download APK

- **Latest APK (`arm64-v8a`):** [`releases/gridpop-v0.1.0-arm64.apk`](https://github.com/Mohammad3786/gridpop/raw/main/releases/gridpop-v0.1.0-arm64.apk) (`17.6 MB`, well under the 40 MB PRD target — Android 8+)
- **SHA-256:** `64aeb817b168246fb663c48e4619ba928d83582e67901aec7efc5660cc09d813`

## What's Included (P0 Launch Scope)

- **Pure Dart game core** (`lib/core/`, zero Flutter/UI imports):
  - 64-bit occupancy bitboard (`Board`) with union-mask atomic row & column clearing
  - 37-piece catalog (`PieceCatalog`): single cell, lines 2–5 (H/V), `2×2`, `3×3`, `2×3`, `3×2`, corner L, classic L/J, large corner L, T, and Z/S rotations
  - Exact scoring formula: `1` pt/cell, `10 × L × (L + 1) / 2 × C` line clears, combo reset after `3` non-clearing moves, `+300` board clear bonus
  - Deterministic Mulberry32 seeded PRNG (`SeededRng`) with serializable state
  - **Published fairness rule** (`PieceSpawner`): weights depend **only** on `score` and `board` state; every new 3-piece tray guarantees at least one fitting piece
  - One-time revive: clears central `4×4` (rows 2–5, cols 2–5) and deals a fitting set
  - Save format with `schemaVersion` migration (including v1 → v2 migration)
- **Flame 2D rendering** (`lib/game/`):
  - Ceramic warm-paper 8×8 board with tactile bevelled tiles
  - Ghost drop preview & golden line-clear highlight halo
  - Pop-in bounce, line-clear flash, gentle screen shake, particle bursts, shockwaves, and floating combo/score text
- **Flutter screens & UX** (`lib/screens/`, `lib/widgets/`):
  - **Splash → Home → Game → Revive Offer ("No thanks") → Results**
  - Thumb-safe drag-and-drop 3-piece tray (lifted above touch point)
  - Skippable 3-move guided tutorial ending with a double line + full board clear (`+300`)
  - Pause modal, auto-save on lifecycle pause, instant resume mid-run
  - **Settings**: Sound effects, ambient music loop, haptics, **color-blind geometric patterns** (8 distinct tile glyphs), privacy/ad consent toggle (UMP-ready, off by default for DPDP readiness), Remove Ads (`₹149` placeholder), Restore Purchases, Replay Tutorial, Published Fairness Rule dialog
- **Service interfaces** (`lib/services/`):
  - `StorageService` (Hive CE + in-memory test double)
  - `AudioService` (11 lightweight procedural WAV assets in `assets/audio/`)
  - `HapticsService`
  - `AdsService` (enforces no interstitial in first 3 runs, max 1 per 3 minutes, instant revive when ads removed)
  - `PurchasesService` (persisted local receipt for Restore Purchases; ready for `in_app_purchase`)
  - `AnalyticsService` (logs all 8 PRD events locally; ready for Firebase Analytics)
  - `ConsentService` (ready for Google UMP SDK)

## Verification

Run static checks and all tests (including the **10,000-run seeded fairness simulation**):

```bash
flutter analyze --no-fatal-infos
flutter test
```

Latest verified test output:
- **22 / 22 tests passed**
- **10,000 seeded runs:** `avgMoves=41.2, min=7, max=179, avgScore=714.6, avgLines=14.8`

## Open Decisions (from PRD v0.1)

1. Final game name & trademark/store check
2. Final visual theme review (currently warm ceramic daylight theme)
3. Final price for **Remove Ads** (placeholder `₹149`)
4. Simultaneous Android + iOS launch vs. Android-first
5. Live SDK wiring before store release: Google AdMob + UMP, `in_app_purchase`, Firebase Analytics/Crashlytics/Remote Config
