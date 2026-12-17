# Navigation and chrome

Read this before adding a screen, a route, a toolbar or a header/footer that floats over scrolling content.

## Routes

- Everything goes through `Router` (`Navigation/Router.swift`): `push(_:)`, `pop()`, `presentModal(_:)`,
  `dismissModal()`. It owns one `NavigationPath` and one `presentedSheet: ModalRoute?`.
- Add a screen by extending `Route` (push) or `ModalRoute` (sheet) in `Navigation/Route.swift`, then handle it
  in the single `switch` in `RootView`/`ContentView`. Never add a second navigation mechanism, never present a
  sheet directly from a child view, never keep a local `isPresented` flag for a screen-level sheet.
- Selecting a chat while a sheet is open uses `selectChat(id:)`: it stashes a `pendingRoute` and dismisses the
  sheet, then `pushPendingRouteIfNeeded()` runs after the dismissal. Do not `push` and `dismiss` in parallel —
  the push is dropped by the system.
- `Router` is `@Observable` and injected once; screens read it from the environment. Do not pass a `Binding`
  to a path.

## Tabs and stacks

- `MainTabView` uses the native `TabView`; every tab owns its own `NavigationStack` bound to the router's path.
  Keep the system tab bar — no custom bar, no custom transitions between tabs.
- Tab titles and icons come from the asset catalog and from `Localizable.xcstrings`; the tab bar is not styled
  per screen.

## Toolbars

- Keep the system toolbar (`.toolbar`, `.principal`, `.navigationTitle`) and its own configuration. Only the
  chat list title is 18 pt bold rounded with a leading catalog icon at 23 pt and a 6 pt gap
  (`Theme.chatListTitle`, reference `ChatListTitle`). Every other `.principal` title is 17 pt semibold rounded
  (`Theme.toolbarTitle`, reference `ToolbarTitle`).
- Toolbar buttons carry an `accessibilityLabel`; icons are catalog images with `.renderingMode(.template)`.
  Never draw or generate an icon (no hand-made SVGs, no SF Symbols outside the back chevron); ask instead.

## Buttons

- A button is 44×44 pt by default (except the ones a screen sizes explicitly); the icon inside is 28×28 pt.
- Do not add a background to the toolbar yourself. When content must scroll under it, use `topVariableBlur()`
  and, for glass content inside the bar, `.sharedBackgroundVisibility(.hidden)`.

## Context menus

- Chat bubbles use the native `.contextMenu`. Give the content its own preview shape with
  `.contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 22))`: without it the system masks the
  lifted bubble with the menu's corner radius and cuts a two-line bubble.
- Never hand `UIContextMenuInteraction` a custom preview for a bubble. Hiding the source view and showing it
  again outside the system's dismissal animation reads as a teleport, and the preview platter adds a plate
  behind emoji-only content.
- Emoji-only bubbles have no background: skip the content shape so the mask follows the glyphs — no plate,
  no corner clip.
- Menu icons follow one rule: primary (black in light, white in dark) for normal actions, red for
  destructive ones — `.tint(.primary)` on the content plus `.tint(Theme.colors.red)` on the destructive
  button.

## Floating chrome

- `topVariableBlur()` (`Features/ChatList/ChatListModifiers.swift`, BlurUIKit `VariableBlur`) is required on
  every screen whose header or footer floats over scrolling content: chat list, chat, new message, mnemonic
  screens, settings. Do not replace it with an opaque fill and do not add a native `scrollEdgeEffectStyle` on
  top of it.
- In a bottom sheet with a toolbar, call `topVariableBlur(color:)` with the sheet's background color
  (export and forward sheets use `Theme.colors.secondaryBackground`), never the default screen background.
- Bottom chrome (composer) belongs in `safeAreaInset(edge: .bottom)`; the scroll view keeps
  `.defaultScrollAnchor(.bottom)` and hides the keyboard on `.onScrollPhaseChange` through
  `KeyboardTracker.dismiss()`. `.scrollDismissesKeyboard` is not used on the chat: its modes drop the
  keyboard without the composer animation.
