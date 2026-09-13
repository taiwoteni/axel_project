# Axel — Design System & UI Revamp Brief

> **Purpose of this document.** This is the context brief for **Claude Design** to perform a
> complete UI/UX revamp of the Axel mobile app. It documents (1) what Axel is, (2) how the
> Flutter code translates into on-screen design, (3) the *current* design system — color,
> type, spacing, motion, components, (4) a screen-by-screen inventory, and (5) the known
> issues and the revamp brief. Read this end-to-end before proposing or applying changes.
>
> **Platform:** Flutter (Dart). **Location of all UI:** `axel_app/lib/`. There is **no
> design-token layer, no component library, and no design framework** — styling is inlined in
> each widget. Part of the revamp's value is introducing real tokens (see §7–§8).

---

## 1. What Axel is

Axel is an Instagram-style social app (built solo, 2023): photo/video **posts**, vertical
**reels**, **stories**, **DMs** (now backed by a REST+WebSocket backend — see
`../axel_backend/`), **profiles**, **follows/friends**, **notifications**, and in-app
**camera** capture. Feature-complete but visually inconsistent and un-systematized. The brand
personality today reads **minimal, rounded, playful, blue-accented**, adapting to OS
light/dark.

---

## 2. How the code translates to design (read this first)

Understanding this is essential to applying a revamp, because there is no stylesheet to edit.

- **Architecture:** `StatefulWidget` + `setState`. Every screen is a widget under
  `lib/ui/`; reusable pieces live in `lib/ui/custom_widgets/`. State/data is largely inline.
- **Styling is inline and literal.** Each widget hardcodes its own look inside `build()`:
  colors via `Theme.of(context).colorScheme.*` **or literal `Colors.*`**, text via
  `GoogleFonts.varelaRound(...)`, shapes via literal `BorderRadius.circular(n)`, spacing via
  literal `EdgeInsets`/`SizedBox`/`Gap`. **There is no `tokens.dart`, no `spacing.dart`, no
  `AppColors`.** To change the accent color globally today you must find/replace
  `Colors.blue` across ~40 files — a primary pain point the revamp should fix.
- **The theme only defines 4 neutral roles** (`lib/utils/theme/theme.dart`). Everything else
  (the blue accent, purple state, gradients) is literal. See §4.1.
- **Where to make changes:**
  - Global color/type direction → introduce tokens and refactor `theme.dart` +
    `custom_widgets/`.
  - A specific component's look → its file in `lib/ui/custom_widgets/`.
  - A specific screen's layout → its file in `lib/ui/` or `lib/ui/pages/`.
- **Naming convention** in this codebase is `snake_case` for locals/methods (non-idiomatic
  Dart, but be consistent with the file you edit).

### File map (where design lives)

| Area | Files |
|---|---|
| Theme tokens | `lib/utils/theme/theme.dart`, `theme_provider.dart` (provider is **unused**) |
| Shared components | `lib/ui/custom_widgets/*` |
| App shell / nav | `lib/ui/home.dart` (`Root`), `lib/main.dart` (splash + routing) |
| Auth / onboarding | `lib/ui/login_page.dart`, `create_account.dart`, `saved_accounts.dart`, `follow_suggestions.dart` |
| Main tabs | `lib/ui/pages/home_page.dart`, `reels_page.dart`, `search_page.dart`, `chat_page.dart`, `camera_post.dart`, `notifications_page.dart`, `explore_page.dart` (stub) |
| Profile | `lib/ui/pages/handle_page.dart`, `lib/ui/handle_pages/{all,only_posts,only_reels,tagges}.dart`, `lib/ui/profile_page.dart` |
| DMs / friends | `lib/ui/chats.dart`, `lib/ui/friends.dart` |
| Creation | `lib/ui/post.dart`, `reel_post.dart`, `camera_util.dart`, `gallery.dart` (**dead code**) |
| Assets | `images/` (PNG/webp illustrations, SVG icons in `images/svg/`), `lottie/` (animations), `fonts/google_sans.ttf` |

---

## 3. Overall visual feel (current)

Minimal, rounded, playful, **blue-first**, OS-adaptive light/dark (**dark-capable, not
dark-first**). Neutral black-on-white / white-on-black surfaces; soft rounded `varelaRound`
type; big `w900` section headers; **gradient-ring circular avatars**; pill buttons; 30px
rounded bottom sheets used instead of dialogs; cheerful Lottie/illustration empty-states with
emoji ("Say Hi 👋", "No Post 😥"). Media surfaces (reels, camera) invert to **pure black**
with translucent circular controls and dark gradient scrims. Glass/blur helpers ship but are
**not actually used** — the app is flat-with-scrims, not glassmorphic.

---

## 4. Current design system

### 4.1 Color

**Theme roles** — the only tokens, from `lib/utils/theme/theme.dart`. Note the *names are
inverted* (`lightmode` has `brightness: Brightness.dark`), and **no accent is defined in the
theme**:

| Role (`colorScheme.*`) | Light | Dark | Used for |
|---|---|---|---|
| `background` | `Colors.white` | `Colors.black` | screen backgrounds, app bars, sheets |
| `primary` | `Colors.black` | `Colors.white` | primary text, active/unselected icons |
| `secondary` | `grey.shade800` | `white70` | muted/secondary text, hints |
| `tertiary` | `grey.shade300` | `grey.shade900` | fills: chips, search field, skeletons, dividers, comment bubble (incoming) |

**Accent (hardcoded literals, NOT in theme):**
- **Primary accent — `Colors.blue`** (and `Colors.blue.shade800` for filled buttons): every
  primary button, link, active tab icon, verified badge, text cursor, "+" story/add badge,
  send button, FAB, sound chip, auth snackbar. **This is the brand color.**
- **Secondary accent — `Colors.purple` / `Colors.purpleAccent`**: signals an *already-connected*
  state (followed/friended thumbs-up badge) and the **read-receipt** chat-bubble gradient.
- **Signature gradient — `[Colors.blue, Colors.purpleAccent]`**, vertical, in `StoryWidget`'s
  avatar ring (the "unseen story" affordance). Seen state = solid `tertiary`.
- **Status/media literals:** `Colors.red` (like/record), `Colors.green` (online dot,
  image-picker), black-with-opacity scrims and translucent control discs.

> Revamp implication: the accent belongs in a token. Today a rebrand = mass find/replace of
> `Colors.blue`.

### 4.2 Typography

- **Primary face: `GoogleFonts.varelaRound`** — a soft rounded geometric sans, used for ~all
  text. (A `google_sans.ttf` is declared as family `Google` in `pubspec.yaml` but runtime text
  uses `GoogleFonts`.)
- Secondary faces, sparingly: **`heebo`** (reel/caption body, ~13.7px), **`rozhaOne`**
  (onboarding "SKIP/NEXT"), **`varela`** (like-row connectors, counts), **`roboto`** (camera
  mode selector).
- **Weight scale:** section headers `w900` (via `HeaderText`, 24px); names/titles `w600`; body
  `w500`; wordmark `w800`; de-emphasized caption text `w200`.
- **Type sizes in use:** 10 (meta/counts), 11–12 (secondary/labels), 13–14 (body/caption), 15
  (username emphasis), 16 (button), 19–20 (sub-headers), 24 (`HeaderText`), 25 ("Hello"), 30
  (wordmark).

### 4.3 Shape & spacing

- **Corner-radius scale:** `6` (carousel dots) · `13` (reel audio chip) · `15` (search field,
  cards, avatar cards) · `20` (post media) · `25` (**pill** buttons, inputs, add-comment pill,
  comment bubbles, `FrostedGlass`) · `30` (bottom-sheet top, login/save pills, input fields).
- **Spacing:** no scale — literal `Gap`/`SizedBox`/`EdgeInsets` (common values 5/7/10/12/15/20;
  fake app bars pad `top: 60`; screen content often `horizontal: 15–30`).
- **Elevation:** essentially flat. Depth comes from **gradient scrims** over media, not
  shadows. `FrostedGlass` (`BackdropFilter blur(10,10)` + gradient, radius 25) and
  `BlurContainer` (`blur(2,2)`) exist but are **unused** in rendered trees.

### 4.4 Iconography

- **`CupertinoIcons` dominate** (nav, actions, badges), with some **Material rounded** icons
  (`arrow_back_rounded`, `send_rounded`, `verified_rounded`) and **custom SVGs** in
  `images/svg/` for reel actions (`heart.svg`, `comment.svg`, `forward.svg`, `play_filled.svg`).
- Active state = **filled** Cupertino variant in blue; inactive = **outline** in `primary`.

### 4.5 Motion

- **`HeartAnimation`** (`custom_widgets/heart_animation.dart`) — one shared scale-bounce
  primitive: `ScaleTransition` `Tween(1 → 1.2–1.5)`, ~150–700ms, forward+reverse. Used on
  likes, thumbs, follow badges, pause buttons, volume toasts, avatar cycling.
- **`AnimatedContainer`** reveals (300–350ms) for expandable reaction rows, notification
  accept/reject, mention autocomplete lists.
- **`PageIndicator`** — animated pill dots (5px dot ↔ 15px active pill, 350ms, radius 6).
- **Lottie** for all loading + empty states (see §4.6).

### 4.6 Imagery, illustration & Lottie

The house style for **empty and loading states** is Lottie animation or illustration PNG +
short emoji caption. Key assets:
- Lottie (`lottie/`): `loading_1` (button spinners), `second_loading` (feed/upload/video),
  `search`, `start_chat`, `chatting`, `no_comment`, `nothin`, `audio_wave` (reel sound chip).
- Illustration PNG/webp (`images/illustrations/`): `no-post`, `no-reels`, `no-mentioned`,
  `no_profile.webp`, `avatar.png`, `security`, `save_password`, app_icon, onboarding avatars.

### 4.7 Component primitives (the reusable kit — `lib/ui/custom_widgets/`)

| Component | File | Current spec (restyle target) |
|---|---|---|
| **StoryWidget** (avatar/story ring) | `story_widget.dart` | circle; outer ring `[blue,purpleAccent]` gradient if unseen else solid `tertiary`; inner white spacing ring; cover image w/ network→cache→`avatar.png` fallback. Universal avatar (sizes 21.5–90; spacings collapse to 0 for plain avatars). |
| **VerifiedIcon** | `verified_icon.dart` | blue `Icons.verified_rounded` over a white disc; default 18. |
| **HeaderText** | `header_text.dart` | `varelaRound` 24 `w900`, left-aligned, `primary`. ⚠️ ignores its `color` param (hardcodes `primary`). |
| **inputEditText** | `text_widgets.dart` | `TextField`; fill `tertiary@0.5`; `OutlineInputBorder` radius 30, `BorderSide(blue, 2)`; blue cursor + blue prefix icon; password eye toggle. |
| **loginButton** | `text_widgets.dart` | 50px full-width `ElevatedButton`; radius 30; `blue.shade800`; label white 16 bold. |
| **FrostedGlass** | `frosted_glass.dart` | `ClipRRect(25)` + `BackdropFilter blur(10,10)` + linear gradient. **Currently unused.** |
| **BlurContainer** | `blur_container.dart` | bare `BackdropFilter blur(2,2)`. **Currently unused.** |
| **PageIndicator** | `page_indicator.dart` | animated pill dots (see §4.5). |
| **HeartAnimation** | `heart_animation.dart` | shared scale-bounce (see §4.5). |
| **PostWidget** | `post_widget.dart` | feed post card (see §6). ⚠️ imports **missing** `post_index_indicator.dart` + `reaction_widget.dart`. |
| **ReelWidget** | `reel_widget.dart` | fullscreen black reel + scrim + left details + right action rail (SVGs). ⚠️ imports **missing** `classes/posts.dart` (`Reel`). |
| **CommentWidget / CommentPage** | `comment_widget.dart`, `comment_page.dart` | chat-bubble comments; gradient fills (own=blue, others=`tertiary`); dynamic corner grouping; thumbs-up like. |
| **VideoWidget** | `video_player.dart` | raw `VideoPlayer` or `tertiary@0.3` placeholder; no chrome. |
| **image_decorations** | `image_decorations.dart` | `BoxDecoration` helpers for circular network/default/cached avatars. |

---

## 5. Navigation map

**Launch (`lib/main.dart` → `FirstPage`):** 5s splash (centered `app_icon` + lowercase blue
**"axel"** wordmark, `varelaRound` 30 `w800`) → routes to `Root` / `FollowSuggestions` /
`SavedAccounts` / login by stored session.

**Tab shell (`lib/ui/home.dart` → `Root`):** a plain custom Material `BottomNavigationBar`
(transparent, no elevation, **labels hidden**, icon 25, selected=filled+blue,
unselected=outline+`primary`). Page swapped by index (prebuilt list, not `IndexedStack`).
**5 destinations:**

1. **Home** `house(_fill)` → `HomePage` (feed)
2. **Chats** `chat_bubble_text(_fill)` → `ChatPage` (DM list)
3. **Post** `plus_app(_fill)` → `CameraPost` (capture)
4. **Search** `search_circle(_fill)` → `SearchPage`
5. **Reels** `play(_fill)` → `ReelsPage`

**Non-tab entry points:** Profile via the Home-header avatar → `HandlePage`; Notifications via
the Home bell; Friends via the Chats FAB; a DM `Chat` from Chats/Friends list; post/reel
composers from the Post tab and the Home flows. `ExplorePage` exists but is an **empty stub,
not wired** in. (Tab order differs from Instagram: Chats is first-class; no dedicated
Activity/Profile tab.)

---

## 6. Screen inventory (what to redesign)

**Auth / onboarding**
- **Login (`login_page.dart`)** — centered scroll column: auto-cycling 100px avatar (pops via
  `HeartAnimation`) → "Hello" → subtitle → 2 `inputEditText` → full-width blue "Login" pill
  (Lottie while loading) → underlined blue "Get Started" link. Feedback via 30px rounded
  bottom sheets + blue snackbar.
- **Create account (`create_account.dart`)** — same skeleton; tappable avatar with blue "swap"
  badge to cycle profile illustrations; 4 fields; blue "Create Account" pill → `FollowSuggestions`.
- **Saved accounts (`saved_accounts.dart`)** — `Wrap` of 175×175 radius-15 cards (85px
  gradient-ring avatar + nickname + small blue "Login"). "Add account" link.
- **Follow suggestions (`follow_suggestions.dart`)** — top "SKIP/NEXT" (rozhaOne) →
  `HeaderText("Popular users")` → `Wrap` of 180×180 tiles (100px ring avatar + blue "+" / purple
  thumbs badge + nickname + "N followers").

**Main tabs**
- **Home feed (`pages/home_page.dart`)** — fake app bar (back, bell→Notifications, 28px
  avatar→Profile) → `HeaderText("Axel")` → 90px horizontal **stories rail** ("Create story"
  first with blue "+") → `Divider` → list of `PostWidget`. Empty = `second_loading` + "No Posts".
- **Reels (`pages/reels_page.dart`)** — fullscreen black **vertical** `PageView` of `ReelWidget`,
  bouncing physics, pre-caches next. No chrome.
- **Search (`pages/search_page.dart`)** — `HeaderText("Search")` → `tertiary` 15px search field
  (blue cursor) → user `ListTile`s (47px avatar, name+verified, "@nickname"). Empty = `search`
  Lottie. (Ranks verified-first, then follower count.)
- **Chats list (`pages/chat_page.dart`)** — `HeaderText("Chats")` → horizontal online-friends
  rail (65px avatars + green dot) → conversation `ListTile`s (50px avatar; name+verified+dot+
  relative time; last message, bold if unseen). Blue FAB (`plus_bubble_fill`) → Friends.
- **Post/Camera (`pages/camera_post.dart`)** — fullscreen black `CameraPreview` + translucent
  circular controls (flash, flip, gallery), 74px ring **shutter** (tap=photo, long-press=video,
  red while recording), left-edge vertical **Reel/Post/Story** mode selector, media-picker sheet.
- **Notifications (`pages/notifications_page.dart`)** — `HeaderText("Notifications")` →
  `ListView.separated` of expandable `NotificationWidget` tiles (blue accept / red reject).
  Empty = `start_chat` Lottie.
- **Explore (`pages/explore_page.dart`)** — **empty white stub.**

**Profile**
- **Handle/profile (`pages/handle_page.dart`)** — the **only real `SliverAppBar` screen**:
  `NestedScrollView` + flexible header (context action icon; 90px gradient-ring avatar with
  edit/follow/thumbs badge; "@nickname"+verified; rich bio with blue @/#/links; 3-col
  Following/Followers/Posts) + **pinned `TabBar`** (grid / reels / tagged) feeding grid pages.
  Own-profile hamburger → rounded bottom-sheet menu (Settings/Privacy/Verify/Logout).
- **Grid tabs (`handle_pages/`)** — `all.dart` = 3-col image/thumb grid (spacing 2, aspect 1);
  `only_reels.dart` = 3-col reel-thumb grid (aspect 0.75); `tagges.dart` = empty placeholder;
  `only_posts.dart` = `ListView` of full `PostWidget`s. Grids are **fixed 3-col, not staggered**.
- **Profile editor (`profile_page.dart`)** — `HeaderText("Profile")` → 90px image with blue
  swap badge (→ `image_cropper`) → name/nickname/bio fields → full-width blue "Save" pill.

**DMs**
- **DM conversation (`chats.dart`)** — custom 100px app bar (back, 35px avatar, name+verified,
  "In Chat", phone+video icons) → `Stack` of scrollable messages (friendship intro block + gradient
  bubbles) + floating blue scroll-to-bottom → `BottomAppBar` composer (camera, expanding field,
  plus/mic, blue paper-plane). Bubbles: outgoing-unread solid blue, outgoing-read **blue→purple
  gradient**, incoming `tertiary`; max 65% width; asymmetric grouped corners. *(Now backed by
  the REST+WS backend.)*
- **Friends (`friends.dart`)** — `HeaderText("Friends")` → `ListTile`s (50px avatar + online dot,
  name+verified, "Say hi👋…") → opens `Chat`.

**Creation**
- **Post composer (`post.dart`)** — back + `HeaderText("Create Post")` + blue publish; 20px-rounded
  media **carousel** (play/pause overlays, scrims, `PostIndexIndicator` progress); caption field
  with **live @mention autocomplete** and blue @/#; "Share as Reel" blue `Switch`; option rows →
  Camera/Gallery sheets.
- **Reel composer (`reel_post.dart`)** — fullscreen black looping video; bottom-left avatar +
  nickname + tappable caption + pill "…'s Original Sound"; top-right blue "Send" pill; `%` upload
  Lottie; caption bottom sheet. FFmpeg compress.
- **Camera util (`camera_util.dart`)** — reusable fullscreen capture (flash/flip controls, 76px ring
  shutter, review state with clear/add/send circles). `gallery.dart` is **dead commented-out code**.

---

## 7. Known issues, debt & opportunities (fix in the revamp)

1. **No token system.** Accent `Colors.blue` and every radius/spacing are literals across ~40
   files. Introduce `AppColors`/`AppTypography`/`AppSpacing`/`AppRadius` (or a proper
   `ThemeExtension`) and route the accent + purple state + gradients through it.
2. **Theme is minimal & inverted.** Only 4 neutral roles; `lightmode`/`darkmode` names are
   opposite their `brightness`. `theme_provider.dart` (manual toggle) is defined but **never
   wired** — the app just follows OS. Consider a real theming layer with an in-app toggle.
3. **Fake app bars.** Most screens simulate an app bar with `Container(padding: top:60,
   height:90)` instead of `AppBar`/slivers, so status-bar handling and scroll behavior are
   inconsistent. Only `handle_page.dart` uses real slivers. Standardize.
4. **Missing files break the build.** `post_widget.dart`/`post.dart` import
   `post_index_indicator.dart` + `reaction_widget.dart`, and `reel_widget.dart` imports
   `classes/posts.dart` (`Reel`) — **these files don't exist**, so the app currently does not
   compile. The revamp of `PostWidget`/`ReelWidget` should recreate or replace these
   (progress bars + reaction badges + a `Reel` model).
5. **Unused glass helpers.** `FrostedGlass`/`BlurContainer` ship but aren't rendered — decide
   whether the new direction embraces glassmorphism (then actually use them) or drops them.
6. **`HeaderText` ignores its `color` param** (hardcodes `primary`) — fix when restyling.
7. **Grids aren't staggered** despite importing `flutter_staggered_grid_view` — opportunity for
   a richer profile/explore grid.
8. **`ExplorePage` is an empty stub** and **`gallery.dart` is dead code** — either build Explore
   into the revamp or remove the stubs.
9. **Contrast/accessibility** unaudited: `secondary` greys, white-on-blue, and scrim text need a
   contrast pass; touch targets and dynamic type should be checked.

---

## 8. Revamp brief (directive for Claude Design)

**Goal:** a cohesive, modern, accessible redesign of Axel that keeps its playful, rounded,
social personality while systematizing the design language.

**Preserve (brand equity):**
- The **blue-forward** identity and the **blue→purple** signature gradient (esp. the story
  ring) — evolve, don't discard.
- The **`StoryWidget`** avatar as the universal primitive, **rounded/pill** shapes, and the
  **Lottie/illustration empty-state** personality with light emoji.
- Feature parity and the screen set in §5–§6; OS-adaptive light **and** dark.

**Improve:**
- Introduce a **real token system** (color incl. a named accent, type scale, spacing scale,
  radius scale, elevation) and refactor `theme.dart` + `custom_widgets/` to consume it.
- Establish a **consistent component kit** (buttons, inputs, chips, cards, app bars, sheets,
  tab bars, avatars, badges) with defined states (default/hover-n/a/pressed/disabled/loading).
- **Standardize app bars/navigation** (real bars/slivers; consider elevating Profile and a
  working Explore into the shell).
- Tighten **typography hierarchy**, **contrast/accessibility**, and **spacing rhythm**.
- Decide a clear stance on **depth**: flat-with-scrims vs. genuine glassmorphism (and then use
  the glass primitives or remove them).

**Constraints:**
- Target is **Flutter**; deliver changes as edits to `theme.dart`, `lib/ui/custom_widgets/*`,
  and screen files (or new token/theme files). Match the surrounding code style.
- Cover every screen in §6 and every primitive in §4.7. Note where a change requires the
  currently-missing `post_index_indicator.dart` / `reaction_widget.dart` / `classes/posts.dart`.
- Provide the design direction (palette, type, components, key screens) plus the mapping of
  each design decision back to the files that implement it.
