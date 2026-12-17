<div align="center">

  <img src="https://github.com/user-attachments/assets/e54561b6-0a13-4fbb-af9f-88e0ea252e42" alt="Bloom Logo" width="150"/>
  <br/>

  # Bloom

  <p align="center">
    <a href="https://developer.apple.com/ios/"><img src="https://img.shields.io/badge/iOS-18.0%2B-black?style=for-the-badge&logo=apple" alt="iOS 18+"/></a>
    <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-5.0-orange?style=for-the-badge&logo=swift" alt="Swift 5"/></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPLv3-green?style=for-the-badge" alt="License GPLv3"/></a>
  </p>

  <p align="center">
    End-to-end encrypted iPhone messenger built with SwiftUI.
  </p>
</div>

---

## What it is

Bloom is an end-to-end encrypted messenger for iOS 18+ (Liquid Glass on iOS 26). The UI is SwiftUI with
Liquid Glass; messaging, crypto and encrypted storage live in the bundled
`BloomRoot` Go SDK. An account is a 12-word recovery phrase instead of a
password.

The current app target is **iPhone-only**. It includes:

- onboarding with a Face ID / recovery-phrase sign-in flow;
- chats with search, pagination, optimistic sending and a custom glass message
  menu (reactions, copy, reply, forward);
- user search and pending-chat creation;
- settings for profile, appearance, encryption keys and fingerprint, recovery
  phrase, storage, notifications, language, About/legal/contact, logout and
  account deletion;
- English and Russian localization in `Bloom/Localizable.xcstrings`.

## Requirements

- Xcode 26 or newer
- iOS 18+ device for local runs and tests (the simulator is not used locally)
- `BloomRoot.xcframework` in the repository root — the project links it and will
  not compile without it
- For the scripts: `swiftformat`, `swiftlint`, `Pillow` and `ffmpeg` (see
  [`docs/device-workflow.md`](docs/device-workflow.md))

## Build

1. Clone the repository:
   ```bash
   git clone https://github.com/ephmrl-team/Bloom-iOS.git
   cd Bloom-iOS
   ```
2. Put `BloomRoot.xcframework` in the repository root. The binary is distributed
   separately; to build it from [`bloom-root`](https://github.com/ephmrl-team/bloom-root):
   ```bash
   go install golang.org/x/mobile/cmd/gomobile@latest && gomobile init
   git clone https://github.com/ephmrl-team/bloom-root && cd bloom-root
   gomobile bind -target=ios -o BloomRoot.xcframework ./client
   ```
3. Open `Bloom.xcodeproj`, select your team under *Signing & Capabilities*, and
   run. Or build from the command line:

```bash
xcodebuild -project Bloom.xcodeproj -scheme Bloom \
  -destination 'generic/platform=iOS' -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

## Checks and tests

```bash
./Scripts/verify.sh              # AGENTS.md length, file sizes, security audit, format, lint, builds
./Scripts/check-file-size.sh     # every source file <= 250 lines
./Scripts/security-audit.sh      # no print/NSLog, ATS exceptions, force try/cast, or secrets
swiftlint lint --strict          # rules from .swiftlint.yml; warnings fail
swiftformat --lint Bloom         # formatting from .swiftformat
```

`Bloom.xctestplan` has **Default** (unit and UI tests) and **Performance**
(launch and scroll metrics, disabled by default). Locally tests run on a
connected iPhone:

```bash
xcodebuild test -project Bloom.xcodeproj -scheme Bloom \
  -destination 'platform=iOS,id=<DEVICE ID>' -only-testing:BloomTests

xcodebuild test -project Bloom.xcodeproj -scheme Bloom \
  -destination 'platform=iOS,id=<DEVICE ID>' -only-testing:BloomUITests
```

CI (`.github/workflows/ci.yml`) runs static checks, then builds Debug and
strict-concurrency variants and runs `BloomTests` on a simulator when
`BloomRoot.xcframework` is present. Without the framework the build job is
skipped.

## Device workflow

```bash
./Scripts/run_on_iphone.sh              # build, install and launch on the connected iPhone
./Scripts/run_on_iphone.sh --release    # same, Release configuration
./Scripts/visual_check.sh screen --run  # screenshot -> build/screen.png
./Scripts/visual_check.sh anim 4        # 4 s recording -> build/sheet.png
```

Full setup, permissions and capture details are in
[`docs/device-workflow.md`](docs/device-workflow.md).

## App modes

The backend is selected at launch in `Bloom/App/AppMode.swift`:

- **dev** — default for Debug builds; talks to the real backend.
- **mock** — in-memory backend with fake users and chats, Debug-only and opt-in:
  `-AppMode=mock`, optionally `-MockScenario=empty|error|large`. In this mode
  *Continue with Face ID* enters the app without credentials. UI and
  performance tests use this mode.
- **release** — production; the real `BloomRoot` client is the only backend.

## Project layout

```
Bloom/
  App/          entry point, root view, auth flow, tabs
  Navigation/   Router, routes, app state
  State/        BloomManager, MessagesStore, API, BloomRoot, models, mocks, push
  Core/         Theme tokens
  Components/   reusable views
  Helpers/      Keychain and iCloud Keychain
  Extensions/   shared view and type helpers
  Features/     Auth, ChatList, Chat, NewMessage, Profile, Settings, Saved, Debug
  Resources/    bundled animation resources
  Assets.xcassets
BloomTests/             unit tests (Swift Testing)
BloomUITests/           UI tests (XCTest, mock backend)
BloomPerformanceTests/  launch and scroll metrics (device only)
Scripts/                build, device, capture and check scripts
docs/                   reference notes behind AGENTS.md
```

## Security notes

- Messages and keys are handled by `BloomRoot`; this repository contains the UI
  and local credential handling.
- Credentials are stored in the Keychain as device-only items. The recovery key
  for *Continue with Face ID* is the one exception: it lives in the
  synchronizable `pw.bloomapp.icloud` service so the account can be restored on
  another device.
- Viewing the recovery phrase in Settings is gated by `LocalAuthentication`
  with `deviceOwnerAuthentication` (Face ID or device passcode). The app itself
  opens without a biometric check and is not Face ID-locked.
- Screens showing the recovery phrase or keys call `.hidesSensitiveContent()`,
  which covers them when the scene is captured or inactive.
- Logout keeps the local database key by design so the encrypted local database
  remains readable on the next launch.

## Current limitations

- `BloomRoot.xcframework` is distributed outside this repository.
- Message and chat deletion are currently paused; the UI exposes copy, reply
  and forward.
- Voice-note recording code is parked and its button is disabled.
- Local tests and profiling require a physical iPhone; CI uses a simulator for
  unit tests only.

## Docs and contributing

Read [`AGENTS.md`](AGENTS.md) before changing code. Deeper notes are in
[`docs/reference.md`](docs/reference.md), with focused guides in
[`docs/navigation.md`](docs/navigation.md),
[`docs/animations.md`](docs/animations.md),
[`docs/security.md`](docs/security.md) and
[`docs/device-workflow.md`](docs/device-workflow.md).

## License

Bloom is released under the **GNU GPLv3** license. See [LICENSE](LICENSE).
