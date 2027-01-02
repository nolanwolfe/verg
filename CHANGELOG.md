# Changelog

All notable changes to Verg are logged here as they're made. Dates are
when the change was written, not necessarily released.

## 2.3 (build 50) — audit fixes, growth features, CI

The `/ontheverg` page still has its old wording in this build, on purpose.
Merging that change publishes it at once, and the code only works from this
build on. The new copy goes live once 2.3 (50) is on the App Store:
"Thirty days of The Golden Age, free. Here's your code." and "Redeem in Verg
under Settings → Redeem Access Code. One per phone."

### Fixed — Xcode Cloud archive failed inside RevenueCat

The Xcode Cloud "Verg | Default" archive failed on `main` and on this branch
with four errors in RevenueCat's own source (purchases-ios 5.55.1,
`PaywallColor.swift` and `CustomerCenterConfigData.swift`: "Invalid
redeclaration of synthesized memberwise init" and "Ambiguous use of init").
The newer compiler rejects the memberwise initializer that 5.55.1 relied on;
5.109.0 declares it explicitly. `Package.resolved` now pins 5.109.0, within
the existing up-to-next-major 5.x requirement.

### Fixed — the paywall sometimes forgot which page you tapped

Tapping a locked page should open the paywall with "October 26 is still
here." The date was assigned in `onAppear`, after the first render, to a
property that wasn't `@Published`, so the line only appeared if something
else redrew the paywall. Often it showed the generic line instead. Found by
the new CI, where the same test passed on one simulator and failed on
another.

### Added — On this day

Your Journal now opens with one quiet row above the grid when there is a page
from this day a year ago (the oldest anniversary wins) or, failing that, a
month ago. Tapping it opens that page on its own, even if it has since gone
into a book. A page outside the free 7-day window shows a lock and "This page
is still here. The Golden Age opens it." Tapping it then opens the paywall,
which names the page, the same promise the locked grid makes. Matching
(`OnThisDay.find`) is pure and covered by `OnThisDayTests`, including Feb 29
not borrowing Feb 28.

### Fixed — subscription changes apply while the app is open

Subscription state was read only at launch, and after a purchase or restore
in the same session. A renewal, expiry, refund or background-completed
purchase showed only after a cold start. PurchaseService now follows
`Purchases.shared.customerInfoStream`, so The Golden Age turns on or off
when RevenueCat says it changed.

### Added — share your session as a story

The Time Reclaimed card, the screen after a saved page, has a Share
button. It hands the share sheet a 1080×1920 image:
- the candle
- the minutes ("24 minutes on paper, instead of scrolling.")
- days lit
- a small "Verg 🕯️ journal on paper / verg.app" mark

The handwriting is never in it: the page stays on the phone, and only the
minutes travel. It uses fixed colours, so every card looks the same whatever
the phone's appearance. It's rendered once with `ImageRenderer`
(`ShareStoryCard`), and only for sessions of at least a minute.

### Changed — about 8 MB smaller download, same sound

- **Rain and fire loops:** now Apple Lossless, roughly half the size of PCM,
  bit-identical audio, and still gapless. Focus stays PCM, because ALAC
  padded its odd length with 52 ms of silence that would click at every
  loop.
- **End chime:** was a 24-bit, 96 kHz studio master (4.4 MB). It's now a
  16-bit, 44.1 kHz copy (1.4 MB) under the same name.
- **Repo cleanup:** removed about 18 MB of duplicate audio that was never in
  the app (`Resources/ambient_*.caf`, `Sounds/bell_start.mp3`,
  `Sounds/bell_end.wav`), plus a stray `.DS_Store` and a tracked
  `xcuserdata` file that `.gitignore` already excludes.

### Added — "Same time tomorrow": a reminder offer after a saved page

The daily reminder lived only in Settings, so most writers never turned it
on, and it is the cheapest way to bring someone back tomorrow. Now, after a
saved page, anyone without a reminder is offered one once, at the time they
just wrote: "Same time tomorrow. A reminder at 9:41 PM each day." Choosing
Remind me asks iOS for permission and, on a yes, turns on the same Daily
Reminder as Settings, using the scheduling code it now shares
(`SettingsViewModel.scheduleDailyReminder`). The offer never appears on the
same pass as the seventh-page paywall. It's stored as
`AppSettings.hasBeenOfferedReminder`, which decodes as false from older data,
and UI-test launches mark it as already offered.

### Fixed — ambience you turn on now actually plays

Three causes of "I turned the music on and nothing played" from the timer.

- **The silent switch muted it.** The whole app ran on `.ambient`, which
  obeys the ring/silent switch, so a phone left on silent swallowed
  ambience the writer had just switched on. While ambience plays, the
  session is now `.playback`, and it returns to `.ambient` when ambience
  stops. Both modes mix with other apps' audio. The end bell, which rings
  as ambience fades, is audible on silent too.
- **Sound and ambience could disagree.** Sound off takes ambience with it,
  but turning ambience on (timer button, timer picker, Write-tab picker,
  Settings) left Sound off: music on, bells silent, and the pill showing
  muted. Turning ambience on now turns Sound on.
- **Choosing a new track left the old one playing.** `startAmbience`
  overwrote the player without stopping it, so the old loop played under
  the new one with nothing left to stop it, even after the session ended.
  The old track now fades out first.

### Changed — the app opens on Your Journal

Every launch lands on the Journal tab instead of Write, so your own pages are
the first thing you see. Write is still one tap away. Pinned by
`testLaunchOpensOnYourJournal`.

### Fixed — unselected tabs were nearly invisible in light mode

The floating tab bar's light-mode tint was `1E1B1400`, which has an alpha of
00, so the bar was only `.ultraThinMaterial`. Over a journal full of photos,
the unselected icons, drawn in the pale `tertiaryText`, faded into the
pictures. The bar now has a frosted-paper body (80% paper over the
material) and unselected tabs use `secondaryText`. Dark mode is unchanged
apart from the slightly brighter unselected grey.

### Changed — your own questions are part of The Golden Age

The Oracle is free: anyone can open it and draw from the eighty built-in
questions. Writing your own questions and folders (New question, New folder
in Your questions) shows a free writer the paywall instead. Questions written
before this stay readable, selectable and editable. The paywall gains a
fourth line: "Your own questions, kept in folders." The UI tests for the
built-in Oracle run as a free writer, and
`testOwnQuestionsAreGoldenAgeForFreeWriters` checks the gate.

### Added — ONTHEVERG gives thirty days of The Golden Age

The code on verg.app/ontheverg works again, as a public promo rather than the
lifetime code it was before it leaked: redeemed under Settings → Redeem Access
Code, it grants The Golden Age for 30 days, once per phone. The grant is kept
in the Keychain (this device only) so reinstalling does not restart it. A
single `PurchaseService.hasPremiumAccess` (paid, friends & family, or a running
promo) now backs every gate. The page copy is updated to match. **Merge the
site change only once this build is on the App Store**: until then the live
app still rejects the code.

### Security — wrong codes at the app lock are now rate-limited

The lock screen accepted unlimited guesses, so a four-digit code fell to
whoever held the phone in under an hour. The first four wrong codes are free;
then entry closes for 1 min, 5 min, 15 min, and an hour per attempt after
that. The count lives in the Keychain (this device only), so relaunching or
reinstalling does not reset it, and the confirm-to-disable sheet goes through
the same check. The count is forgotten after a day with no wrong code. Face ID / Touch ID stay available throughout, and a correct
code or a successful scan clears the count.

### Security — the app lock fails closed if the Keychain can't be read

Any Keychain read error used to look like "no code set", which opened a locked
journal. Only "item not found" means no lock now. Any other error keeps the
gate up, and the app re-checks when it becomes active.

### Fixed — changing the reminder time scheduled it at the old time

`@Published` emits before the property is stored, so the reschedule read the
previous time. The new time is now passed through.

### Fixed — a relight was lost on the next page, and on a cold launch

Two ways the relight failed to keep a subscriber's count. Writing the day
after a relit day reset `daysLit` to 1, because `recordSession` only continued
from a *written* yesterday. And `CandleService` evaluated the gap at launch,
before the subscription check returned, so every subscriber looked free and a
"went out" was saved that the later re-run could not undo. Now a gap that
relights fully covered continues the count, and a gap is never put out until
the entitlement is actually known. Re-evaluating the same gap also no longer
appends the same relit date on every refresh.

### Fixed — opening the paywall or camera from the timer restarted it

A `.fullScreenCover` fires the presenter's `onDisappear`/`onAppear`, which
stopped the session and started a new one, bell and all. The session now
starts once, and is only stopped when the timer screen really closes.

### Fixed — smaller things

- **Brightness:** the dim level survives locking the phone mid-session.
  Swipe-to-dim no longer goes dead afterwards.
- **Library photos:** a pick (HEIC, iCloud) is no longer dropped when it
  loads after the picker closes.
- **Camera:** the session stops while a photo is being framed, and restarts
  on retake.
- **Restore:** a failed restore shows the real error, not "No purchases
  found".
- **Notifications:** the reminder switches turn off if notifications were
  disabled for Verg in iOS Settings.
- **Guide replay:** replaying the guide keeps the saved weekly pace instead
  of resetting it to 5.
- **"N days this year":** counts only this year.
- **Books:** deleting a page from a book keeps the book's colour and note.
- **Camera permission:** with access denied, the viewfinder says so and
  offers Open Settings, instead of a spinner that never finished.
- **Smoother scrolling:** the fullscreen viewer frames each page once on
  load instead of on every drag frame, and the Archive heatmap builds its
  year grid once per render instead of once per cell.

### Fixed — the start bell played a system chime instead of Verg's

`bell_start.mp3` was never added to the target. The code now asks for the
bundled copy of the same audio (`27421__kerri__zenbell_1.mp3`).
## 2.3 (build 49) — free ritual, paid archive; long-term-use fixes (2026-12-13)

- Pin RevenueCat purchases-ios to 5.109.0: Xcode Cloud archive failed on 5.55.1 ("Ambiguous use of 'init'" in PaywallColor.swift).
- Paywall: auto-renewal terms (price, period, how to cancel) shown directly under the purchase button (Cal. auto-renewal law, App Review 3.1.2).

### Changed — the ritual is free
- Any timer length, ambience, and the in-session ambience/mute controls are free
  for everyone. "This Week" and "Total Pages" stats tiles are free.
- The Golden Age now sells only what it holds: every page past the rolling 7-day
  window, full insights, and one relight a week. Paywall feature list rewritten
  to match.
- Local StoreKit prices set to $5.00/month and $60.00/year (3-day trial on yearly).

### Fixed — long-term use
- **Relights were thrown away.** A relit day kept the candle on launch, but the
  next page reset the run to 1 because `recordSession` only looked at the last
  *written* day. A relit yesterday now carries the run.
- **Deleting today's page wiped the whole run** (uncommitted build-48 change).
  It now steps the run back one day; writing again today restores it.
- **A relight could be spent twice for one day** when the app was opened more
  than once — re-evaluation re-appended the same date.
- **Candle never re-evaluated on return.** Coming back after midnight (or after
  days away) left Home showing yesterday's state until the tab was re-entered.
  Now refreshed on every foreground and on the system day-change.
- **Daily reminder fired on days already written**, froze the timer length from
  the day it was set, and was never re-armed. Replaced by `ReminderService`: 14
  one-shot reminders, rebuilt on foreground and after every page, skipping days
  already written, naming the run only when it's certainly true.
- **Total Pages disagreed with the journal** after any delete (it read the
  ever-increasing milestone counter). Now counts pages actually kept.
- **Journal lag on large archives:** grid thumbnails are cached on disk
  (Caches/Thumbnails), so a cold launch no longer re-decodes every 2048px page.

## [Unreleased] — build 19 (Library redesign, book customization, tab bar)

### Changed — the page format is 3:4, and photos are no longer cropped on save

Two changes that belong together.

Photos are stored whole. `PageCapture.framed(_:)` now runs at display time
instead of on the way to disk, so the format is a decision rather than a
commitment: change `aspectRatio` and every page ever saved re-frames itself,
including the parts a previous format discarded. Until now the crop was baked
in at save, which meant each format change quietly destroyed pixels and could
never be walked back. The viewfinder mask becomes a guide rather than a crop —
what falls outside it is still captured.

The format itself goes from landscape 3:2 to portrait 3:4. The 3:2 frame had
been chosen for an open two-page spread, and the premise was wrong: a session
produces one page, which is what the data model has always called it.
Landscape cost three things at once. The phone is portrait-locked, so framing
a portrait page through a landscape band meant backing away until the writing
was small — the owner has found single pages awkward to photograph since the
app was built, and this is why. Reviewing a 3:2 image on a portrait screen
filled about a third of it, so reading your own handwriting needed a zoom. And
a centre-crop to 3:2 discarded ~45% of a portrait library photo; measured
across 35 real pages, 3:4 keeps 89.9% where 3:2 kept 54.6%.

3:4 (0.75) also sits inside the range a real page occupies — Moleskine 0.62,
A5 0.70, Letter 0.77 — so a page fills the frame instead of floating in it.

The one argument against going tall is the grid: square tiles make a calmer
wall. It loses to capture and review, which happen every day, and the wall is
looked at occasionally. 6:7 was considered as the compromise and rejected for
being nearer square than page.

Pages saved before this build were already cropped to 3:2 on disk and cannot
recover what that frame removed; they are re-framed from what remains. Every
page saved from here on keeps its whole photo.


### Added — Lock App

A passcode on the journal, for a phone that gets handed around. Four digits
or a written code, unlocked by Face ID / Touch ID where the phone has it,
with the code as the fallback. Settings → App → Lock App.

The code is never stored. A random salt and a SHA-256 of salt-plus-code go
to the Keychain as `ThisDeviceOnly`, so the lock doesn't ride a backup onto
another phone and a Keychain dump doesn't hand over a passcode the owner
probably reuses elsewhere.

Locking is on `.background` only. `.inactive` fires for a Control Center
pull, a notification banner and a glance at the app switcher, and locking on
those would throw someone out of a session they're sitting in front of — the
same trap the brightness service already learned. `.inactive` instead draws a
cover so the app-switcher snapshot isn't a page of handwriting; it clears on
`.active` without authenticating.

Turning the lock off asks for the current code. Without that the lock is
decorative — anyone holding the unlocked phone could flip the switch.

There is deliberately no recovery. Everything Verg holds is local, so a
"forgot code" door would have to open for exactly the person the lock exists
to stop. The set-up screen says so before it accepts a code. A recovery path
is a later decision, not an oversight.

### Fixed — the lock screen only covered the app, it didn't hide it

The first version drew the lock over the tab content, which left everything
underneath in the accessibility tree: VoiceOver would read out a locked
journal. `ContentView` now marks the content hidden and inert while locked.
Caught by a UI test asserting a Settings row is unreachable through the lock,
and confirmed by removing the fix and watching that test fail.

### Fixed — the legal rows were invisible in light mode

Privacy Policy and Terms of Service had hardcoded `.white` icons sitting on a
white card, so they vanished when the light theme arrived. They take
`primaryText` now — black on light, white on dark.

### Changed — Settings regrouped

Account is the three subscription rows (The Golden Age, Redeem Access Code,
Restore); Redeem goes blue as the one row that grants access without a
purchase. A new App section takes Rate Verg, Appearance — which never had
anything to do with a subscription — and Lock App. About keeps Share Verg and
the two legal rows. `verg.app` joins the version string in the footer.

### Changed — the first paywall review is attributed to Shiloh

At the owner's request. Worth recording that this costs the joke its cover:
"Sibylla" and "Dante" were an oracle and a dead poet, and nobody mistakes
either for a customer. "Shiloh" reads as a real person's testimonial beside a
Buy button, which is what Guideline 2.3.1 and the FTC's 2024 consumer-review
rule are aimed at. The fix, if Review ever calls it, is a one-line revert —
or better, replacing the quote with a real one from App Store Connect.

A new Library tab that carries the whole record of the writing — the
year-by-year ledger, finished books, a GitHub-style days-lit heatmap,
the stat grid, and the full page-milestone ladder out to one million
pages. Journal becomes just the current journal. Books gain rename and
cover-color customization. The tab bar hides on scroll-down and returns
on scroll-up on the Library screen.

### Changed — the paywall is always light

It inverted against the app: daylight over a dark app, a dark room over a
light one. Symmetrical, but it made the screen two different things depending
on a setting. Verg is candle-dark by default and the Golden Age is the summit
— you climb out of the dark into daylight — and that gesture only works if
this screen is daylight every time.

`GoldenPalette` goes back to fixed values rather than adaptive pairs, since a
dark half is now code that can never be drawn, and the probe that read the
app's appearance to decide which way to invert is gone with it.


### Fixed — the trial badge, now that there is a trial

App Store Connect now carries the introductory offer and Monthly is $7.99, so
the paywall showed its trial for the first time — and showed two faults with
it.

- **"3 days free free trial."** The two sources still disagreed on format.
  `StoreProductDiscount.localizedSubscriptionPeriod` appends "free" to the
  period, and the earlier fix for this only corrected the StoreKit path —
  leaving RevenueCat, which is the path a real device actually takes. Both
  now yield the bare period and the paywall composes the words. The CTA had
  the same doubling: "The Golden Age — 3 days free free".
- **"Yearly" was squeezed into three stacked letters** by the badge beside
  it. The plan name no longer compresses, and the badge reads "3 days free"
  rather than "3 days free trial" — shorter, and the same phrase as the CTA.

UI tests match the CTA by prefix now. An exact match passed or failed on App
Store Connect's configuration rather than on the app, which is exactly what
happened the moment the trial went live.


### Added — a UI test target, and the six bugs it found

Nineteen XCUITests that drive the real app, plus a seeded journal so the
screens that only exist once there are pages can be reached. The unit suite
cannot open a sheet, switch a tab, or notice a label going invisible against
its own background, and every defect of that kind this cycle had been caught
by eye — which is why so much of 2.2 shipped unverified.

What it found, all now fixed:

- **Settings showed a stale Sound switch.** `SettingsViewModel` snapshots
  storage at init and outlives a tab switch, so flipping the Sound pill on
  Write left the Settings row reading the old value — the two doorways to one
  setting disagreed.
- **The paywall stopped naming the locked page that opened it.** A `Date?`
  set beside a boolean, presented on the boolean: the same non-atomic pairing
  that once made the page viewer open page one. The cover was built before
  the date landed, so "Aug 11 is still here." fell back to the generic line.
- **The journal grid cropped a third off every page.** Square cells against a
  3:2 page cut the start and end of every line — most of what makes one page
  recognisable at thumbnail size.
- **The duration pill read "0 min"** for a one-second timer, "1 min" for
  ninety seconds, and "1 minutes" in long form.
- **A locked stat leaked its own number**: This Week redacted its value and
  then printed "-9 min vs last week" beneath it.
- **`longestDaysLit` could trail `daysLit`**, rendering as "3, longest 0".
  Now clamped on decode, where pre-rename keys and CandleService's own writes
  can produce it.
- **The free archive window could be walked straight past.** Gating stopped
  at the grid: a locked thumbnail refused to open, but the fullscreen viewer
  was handed the *whole* session list, so opening any page inside the free
  window and swiping read every page in the archive. The lock guarded one
  door and left the corridor open. Locked pages now show the lock in the
  viewer too, and are never decoded.
- **The candle overflowed its frame on small screens**, running through the
  days-lit line on an iPhone SE. `CandleView` draws a fixed 425pt and spills
  out of a smaller box rather than shrinking into it.
- RevenueCat offerings were fetched twice on every launch.

**Known and not fixed: the app ignores Dynamic Type.** `Theme.Typography` is
built from `Font.system(size:)`, a fixed point size, so a person who has set
larger text sees no change anywhere — screenshots at AccessibilityL are
pixel-identical to the default. Every entry in the scale maps to a semantic
style that would scale, but swapping them reflows every screen at once, and
the layouts tuned hardest against fixed sizes are the ones that matter most:
the iPhone SE fit and the paywall's single screen. Left for after 2.2, with
UI tests already in place to catch what it breaks.

Two unreachable screens deleted: `StatsView` (the tab LibraryView replaced)
and `CandleAmbientView` (superseded by VergFlameView). Both still compiled,
so both still had to be kept correct.

Supporting: accessibility identifiers on the tab bar, settings rows and
picker options; DEBUG-only `-VergUITest`, `-VergSeedData` and
`-VergOnboarding` launch flags, inert without them.


### Changed — pages are landscape

The page format goes from portrait 3:4 to landscape **3:2**. A notebook open
on a desk is wider than it is tall; the portrait frame threw away the sides
of a spread and kept dead desk above and below it.

3:2 rather than 16:9 — 16:9 is a cinema crop and would slice the top and
bottom lines off a page. 3:2 is the 35mm frame: landscape enough to hold a
spread, shallow enough to keep the whole page.

The viewfinder is masked to the same shape, so what gets cropped was never
shown as part of the shot. A camera capture is now cropped like everything
else, where before it passed through untouched: a phone held upright gives a
3:4 portrait frame, and the page lives in the band across its middle.


### Added — app icon appearances; scripts can be edited

**Icon.** The catalog carried one image, so iOS derived the dark and tinted
variants itself — and its tinted derivation flattens a dark square with a
small bright flame into a block, losing the flame, which is the whole mark.
All three appearances are declared now. `appstore-dark.png` is the existing
mark, which is already a dark-ground icon; `appstore-tinted.png` is a proper
greyscale conversion where luminance alone carries the candle, which is what
iOS tints. Both are reasonable defaults meant to be replaced — see the
appiconset's README.

**Scripts could not be edited.** Once written, the only way to change one was
to delete it and start over. Rows open the editor now, by tap or from the
context menu, and `PromptEditorView` serves both cases — the fields, folder
picker and validation are identical, only the title and what Save does
differ.

**One word for the thing.** The library called itself "Your scripts" and then
headed its own list "YOUR PROMPTS". Everything user-facing says *script* now,
the paywall's feature line included.


### Changed — light is the default

Appearance now defaults to Light rather than System, including for installs
that predate the setting: the decode falls back to Light, so the app looks
the same on every phone until someone chooses otherwise.

**Four screens were unreadable in light mode**, all the same bug — a
hardcoded dark scrim under text that is now ink:

- the post-session reveal (92% black),
- the milestone celebration (88%),
- the coach-mark notice (70%),
- the camera's saving overlay (60%).

Each is a full-screen takeover whose content uses `primaryText`, so in light
mode it was dark ink on near-black. They share a `Theme.Colors.scrim` token
now. Also fixed: the timer's pause/play glyph was white on a scrim that had
already been inverted to white, and the tab bar's 45% black drop shadow read
as a bruise under a pill floating on paper.


### Changed — a book's date and note hang on the grid's seams

Inside a book, the date range and the note were flung to opposite screen
margins by a `Spacer`, reading as two unrelated labels pinned to the edges.
Each is now centred on one of the two seams between the three columns of
pages below.

Computed, not eyeballed: the grid is three equal columns separated by two
`xxs` gutters, so a seam's centre is `column + gutter/2` — 33.0% and 67.0% of
the content width, not the 33.3%/66.7% that guessing at thirds would give.
Small, but the entire point of the arrangement is that the labels line up
with something. The header takes the grid's own gutter so the two share a
coordinate space.


### Changed — every tab follows Appearance; Verg lights up

- **Verg and Write follow the setting now**, like the rest of the app. Only
  the writing timer and the fullscreen page viewer still pin themselves
  dark — the timer dims the display for the length of a session, and a photo
  viewer is dark in every app there is. The tabs are just rooms, and they can
  be lit.
- Verg's ground is warmer than the rest of the app in both themes: near-black
  by candlelight, the colour of paper held near a flame in light.
- **The ambient glow is scaled to a third in light mode.** Its opacities were
  tuned against near-black, where light has to be strong to register; laid
  over paper at the same values the whole room turned orange. Light adds, and
  in light mode there is already a lit ground under it.
- The rotating word ("candlelight") was ember orange — invisible sitting on
  an orange glow. It takes the room's own ink on paper.
- The year-by-year bar is a plain line again. Gold made a measurement look
  like an award.
- Appearance moved from Guide to Account, directly under The Golden Age, and
  its icon is blue. Restore is gold.
- **The writing timer follows Appearance too.** Its ground, countdown, and
  control chrome all adapt, and its glow is scaled for paper the same way
  Verg's is. The scrims behind the pause and sound buttons invert with it —
  a 40% black disc under white glyphs is a hole punched in a paper page.
  Only the fullscreen page viewer still pins itself dark now, which is how
  every photo viewer behaves.


### Added — Appearance: Light, Dark, System

Settings → Guide → Appearance. Three-way, defaulting to System so the app
follows the phone unless told otherwise.

**How it works.** Every `Theme.Colors` token became a *dynamic* colour that
resolves against the interface style it is drawn in, so the light theme
arrived without a single call site changing — setting the window's scheme is
enough. `Theme.Colors.adaptive(light:dark:)` is the whole mechanism.

**The candle rooms stay dark.** Verg and Write are the same room the ritual
happens in, and Write dims the physical screen the moment you start; a white
candle screen would undo the point of them. They are pinned dark in every
appearance, along with the writing timer and the fullscreen page viewer — a
photo viewer is dark in every app there is.

That decision is made at the *window*, in `ContentView`, not scoped inside
the screens. A scoped `.environment(\.colorScheme,)` left the status bar
black-on-black and a pale tab bar floating over a dark page, because both of
those live outside any single screen.

**The paywall is always the reverse of the app.** In a dark app it is the
break of daylight, as before; in a light app it becomes the one dark room. It
reads the setting rather than the environment, since it is usually presented
from Write or Verg — inheriting *their* scheme would have made it light even
with the app set to light.

Colours that needed a second value rather than an inversion:

- **The accent.** `#D4AF37` on paper is about 2:1 against white and fails as
  text or as an icon. Light mode uses a deeper `#8A6D1E` — same hue, legible
  ground.
- **The primary button.** It was wax cream, which on a cream page made the
  most important control in the app invisible. It is ink on paper now, cream
  on black.
- New `tertiaryText`, `hairline` and `subtleFill` tokens, replacing the two
  dozen `.white.opacity(…)` literals in the Archive — all of which were
  invisible on paper.
- The heatmap's empty cell. The green ramp is untouched; only the ground it
  sits on had to work on both.


### Fixed — tab bar sat on top of the keyboard

Naming a journal on the finish-book prompt raised the keyboard and left the
tab bar stacked on top of it — two pieces of chrome in the same place, the
bar unreachable behind the keyboard. The bar now steps aside whenever the
keyboard is up, anywhere in the app.

### Changed — tab bar back to the 2.1 look; onboarding copy

- **The bar is dark again**, as it was in 2.1: blurred, then taken down into
  black at 72%. Lightening it to a 12% tint made the whole thing hazy *and*
  killed the slider, because a pane of glass needs something dark to sit on
  to read as glass. The translucency belongs to the pane that slides across
  the five tabs, not to the bar — so the pane is clear now, and brighter at
  its rim.
- Settings: History is blue, The Oracle is gold.
- Onboarding projection closes on "…pages you can **touch**", set in white
  rather than grey. The numbers above are the argument; this line is the
  point, and in grey it read as one more caption.
- Closing note is now "One more thing." over "Ratings light the way. They
  help others find Verg 🕯️", allowed two lines.


### Fixed — History picker did nothing; brightness reset on a glance

- **Settings → Guide → History changed only its own label.** Nothing on the
  Archive screen ever read `calendarStyle`, so picking "Calendar" left the
  heatmap exactly where it was. The days-lit section now renders either the
  contribution graph or the month grid, and switching redraws it.
- **Brightness was handed back on `.inactive`.** That phase fires for a
  pulled-down Control Center, a notification banner, a glance at the app
  switcher — all moments when the app is still on screen. The screen jumped
  every time. Only `.background` relinquishes now, which is what the service
  was for.

### Changed — one Sound switch, real glass, header order

- **The Sound pill on Write is now the Sound switch from Settings.** It used
  to toggle *ambience* while wearing the word "Sound", so flipping it left
  the Settings row unchanged and the pair looked broken. One setting, two
  doorways. Ambience keeps its own row in Settings.
- **The tab bar is translucent for real.** It was `.ultraThinMaterial` under
  a 55% black plate — an opaque dark pill with a blur wasted behind it. Now
  `.regularMaterial` under a 12% tint, so the candle's glow and the page
  thumbnails genuinely pass through it.
- Paywall header: the three commands sit together in one size, with the title
  landing under them. "Put the phone down. Light the candle. Write what you
  are." / **"On the Verg 🕯️ of ______"**
- Settings: Ambience, The Oracle, Reminder Time and Restore are blue; the
  rest are gold. "Restore Purchases" is just **Restore**.


### Changed — paywall header is one sentence; trial plumbing fixed

The header now reads as a single thought broken across two weights: the
instructions small on top, the title landing as its ending.

> Put the phone down. Light the candle.
> **Write what you are on the Verg 🕯️ of ______**

Title above instructions made the blank read as a headline with a caption
under it; this way the sentence completes into the blank. When the paywall
was opened from a specific locked page, that page still gets the top line
("March 14th is still here.") — naming the thing they reached for beats a
generic instruction.

**Two trial bugs, both found chasing "I don't see the free trial":**

- The two sources disagreed on format. RevenueCat yields the bare period
  ("3 days"); StoreKit's `introOfferDescription` yields "3 days free". The
  paywall composed `"\(offer) free trial"` around it, so on the StoreKit path
  it read **"3 days free free trial"**, and the CTA read "— 3 days" on the
  other. Both sources now supply only the length via `freeTrialPeriod`, and
  the paywall composes the sentence.
- **A trial could be hidden entirely.** The offer was read only from
  RevenueCat's offering metadata, which can arrive without the introductory
  offer even when App Store Connect has one attached to the product. StoreKit
  is now asked directly as a fallback. It reads the real product and never
  invents an offer — a product with no trial still shows none.
- A paid introductory price no longer counts as a free trial on either path.
  It is an "introductory discount" to the API, and calling one a free trial
  would be a false claim.
- DEBUG builds log the trial state (`[Trial] offer=… eligible=…`) so a
  missing trial can be diagnosed from the device console.


### Changed — the post-session reveal

Reads **"Your session / 24 / minutes / instead of scrolling."** and carries
the candle: "4 days lit 🕯️", formatted by the same helper the Write screen
uses so the two can never drift apart.

- **The number is now the session, not the day.** It was the day's running
  total all along — fine under the old "You've written…" heading, wrong the
  moment the card names it *your session*. On a second or later session the
  day's figure moves to its own quiet line beneath ("41 minutes today"), and
  is omitted entirely when it would just repeat the session back.
- Tighter and bolder: the hourglass is gone, the eyebrow is gold and tracked,
  and the figure is heavier at a tighter track. It is no longer set in
  `.rounded` — rounded read friendly, and this is the screen that should feel
  earned. A hairline of gold separates the number from the totals under it,
  the only ornament on the screen.


### Changed — Settings goes gold; the trial moves onto the plan title

- **Settings icons are gold**, replacing the iOS multicolour set tried in the
  previous build. Three exceptions, each for a reason: Share Verg stays blue
  because sharing is a system action opening Apple's own sheet, and Privacy
  Policy and Terms of Service stay plain white — gilding a privacy policy is
  the wrong tone, and they are the only rows that leave the app. Switches
  remain system blue.
- **The free trial sits beside "Yearly" now**, not under it: a gold capsule
  with the sheen still travelling across the lettering, so it is the first
  thing read on the row rather than a footnote. The post-trial price stays
  underneath, quiet.
- Subtitle: "Put the phone down. Light the candle. Write what you are."
- Feature row 2 drops "paper": "Real progress of who you're becoming, and
  insights to prove it."


### Changed — paywall headline, feature marks, and the trial

- The headline is now **"On the Verg 🕯️ of ______"**. "Becoming" answered the
  question for the reader; the blank hands it back, and whatever they fill in
  is the thing they would be paying for.
- Subtitle: "Put the phone down. Light the candle. Write the words." Three
  imperatives, all of them actions, ending on the one that matters.
- **The three feature marks are one set now.** A filled book stack, a
  procedural candle flame, and a hairline sliders glyph were three different
  weights sitting in a column, so the row read as three unrelated marks
  competing with the words beside them. All three are outlined SF Symbols at
  `.light`: `books.vertical`, `doc.text` (a page and its lines), and the
  sliders that were already right.
- **Yearly leads with the free trial.** It was buried in the same grey as the
  price. The trial is now gold with a slow sheen travelling across it — a
  band inside the gradient rather than a shape over the glyphs, so the text
  never stops being readable, and it holds still under Reduce Motion.
- The price after the trial ("then $59.99/year") is deliberately kept beside
  it, quiet. App Review 3.1.2 wants the post-trial price disclosed where the
  offer is sold, and the "$4.99/mo" on the right of the row is a per-month
  equivalence, not the amount that leaves the account — remove this line and
  the real figure appears nowhere on the screen.


### Changed — gold replaces purple

The accent was `#BF5AF2` — Apple's `systemPurple`, stock and unmodified. It
read as a default rather than a decision, and it was the coolest hue
available on an app built around candlelight: every screen had a warm centre
and a cool frame. It is now gold, `#D4AF37`, which belongs to the flame
without competing with it and was already half-present in the achievement
stars and The Golden Age — so the paid tier's colour is the product's colour.

Gold reads expensive as a line and cheap as a slab, so it is kept to icons,
rules, small type, and thin strokes. Large fills stay cream: the Begin
Writing button is unchanged, only its glow is now warm instead of violet.

Deliberately *not* gold:

- **The days-lit heatmap keeps GitHub's greens.** The ramp is instantly
  legible and universally understood, and that grid's whole job is density
  at a glance.
- **Switches tint Apple's system blue.** A toggle is a system affordance;
  people read blue as "on" without being taught, and a gold switch reads as
  decoration rather than state.
- **Settings keeps its multicoloured row icons** in the iOS Settings idiom —
  blue clock, orange speaker, red bell, green restore, and so on. The rows
  that were purple moved onto that set rather than to gold. The one
  exception is The Golden Age's laurel, which is gold because it is the
  emblem of the thing it names.

### Added — the full spectrum of book covers

Cover colours went from seven browns to twenty-one: the original bindings
first (so every book already on a shelf keeps exactly the cover it had),
then the full spectrum, then two neutrals. Each is mid-saturation rather
than a pure hue — covers render as a gradient down to 35% opacity on black,
and neon reads as plastic at that treatment. The picker is a wrapping grid
now; a single row of twenty-one swatches would have run off the screen.


### Fixed — page viewer stability, brightness ownership; tab bar hover returns

**The page viewer no longer fights itself.** `updateUIView` runs on every
SwiftUI re-render — which, inside a pager, is every swipe and every drag
frame, for every page in the window. It was reassigning the image and
re-running layout each time, and layout ends by writing `imageView.center`.
Doing that underneath a live pinch fights the gesture: the image juddered,
and the zoom could run away as the scroll view's own adjustments compounded
with ours. Now:

- Nothing changed → the scroll view is not touched at all.
- Same page, sharper image → the picture is swapped and the reader's zoom and
  pan are left exactly where they were.
- Different page → full reset, back at 1x.
- Fit geometry is derived from the scroll view's own layout pass (a new
  `ZoomScrollView` reports bounds changes) rather than from re-renders, which
  were never a layout signal.

A page's identity is now carried explicitly, so a recycled scroll view can no
longer show the previous page's picture for a frame.

**Flicking through a long book.** Each pass through the sharp window used to
queue a full-resolution decode, obsolete before it finished — which is why
paging felt worse the more pages a book had. Decoding now waits for the index
to settle; `.task(id:)` cancels that wait, so a page swiped past never starts
a decode.

**Brightness has one owner.** Four screens each saved "the system value" on
appear and restored it on disappear. Two consequences: every tab change
yanked the brightness, and a screen entered *from* an already-dimmed screen
saved that dim level as the system value — bounce between two and the user's
real setting was overwritten for good. `BrightnessService` captures the
user's setting once, before the app first dims anything, and hands it back
only when the app leaves the foreground. Between tabs, brightness simply
stays put.

**Tab bar.** The selected tab regains its pane of hovering glass — blurred,
lit along the top edge, with a warm underglow — sliding between items via
`matchedGeometryEffect` rather than fading in place.

### Fixed — viewer opened the wrong page; more swipe churn

- **Tapping a page in a book opened the first page instead.** The viewer was
  presented with `.fullScreenCover(isPresented:)` alongside a separate
  `selectedIndex`. Those are set together but are not applied atomically as
  far as the presentation is concerned, so the cover could be built while the
  index was still its initial 0. Both the Journal and book screens now
  present with `.fullScreenCover(item:)`, carrying the starting page *as* the
  thing being presented, which cannot come apart.
  - `StatsViewModel.selectSession` and its `selectedSessionIndex` /
    `showFullScreenImage` / `selectedSession` state are gone. They were the
    same split-state pattern and, after the change, unreferenced.
- Swiping between pages no longer reassigns an unchanged image into the
  image view on every render. SwiftUI re-renders every page in the pager on
  each swipe, and pushing a full-resolution photo back into `UIImageView`
  forces a redraw — five pages at a time, that is a visible hitch.
- Page geometry now re-derives when the image's *aspect* changes rather than
  never. Keyed on aspect, not size, so swapping a thumbnail for the sharp
  decode of the same photo does not reset the reader's zoom.
- The picture-retention window widened from ±2 to ±5 pages. A fast flick
  outran ±2, so pages were released and had to re-decode on the way back,
  flashing empty. Only the immediate neighbours hold a full-resolution
  decode; the rest of the window is cheap thumbnails.

### Changed — one page format, larger viewfinder

- **Every saved page is now the same shape.** The camera shoots at the
  `.photo` preset (portrait 3:4), but a library photo arrived as whatever it
  happened to be — 16:9, square, a tall screenshot — and was saved unchanged,
  so the journal held pages of several different formats and the grid and
  viewer framed them inconsistently. Both paths now run through
  `PageCapture.normalized`, which centre-crops to 3:4. A camera capture is
  already that shape and passes through untouched.
  - Centre-crop, not letterbox: bars around a page would read as part of the
    photo.
  - The crop happens before the preview screen, so "Use Photo" always saves
    exactly what was on screen.
- Viewfinder enlarged: side padding 20pt → 8pt, stack spacing 32pt → 20pt,
  and the header and footer tightened. All of it goes to the preview.

### Fixed — journal swiping, close-up capture, and a background-thread write

**Swiping between journal pages.** The fullscreen viewer layers a
swipe-down-to-dismiss recogniser over the pager's own horizontal gesture,
and it was configured to recognise simultaneously with *everything*. So a
sideways swipe between entries also ran the dismiss handler: any downward
drift in the swipe slid the photo around inside its page and faded the
chrome out mid-transition. The dismiss pan now only begins on a
predominantly-downward drag, and only shares touches with its own scroll
view's recognisers.

- A `.cancelled` gesture no longer counts as a dismissal. It shared a branch
  with `.ended`, so a drag the system took away could close the viewer on the
  user's behalf.
- Pages no longer downgrade a decoded full-resolution image back to a
  thumbnail when they leave the sharp window — swiping back and forth
  visibly dropped each page to blurry, then popped it sharp again.
- The full-image cache ceiling (64 MB / 8 objects) sat exactly on top of the
  viewer's own ±2 page window, so every swipe evicted a page that was about
  to be needed. Raised to 112 MB / 12.

**Close-up photos of a page.** The camera asked for
`.builtInWideAngleCamera` directly. That lens cannot focus nearer than about
10 cm — closer than that and the page fills the frame but never comes sharp,
which is exactly the shot this app exists to take. iOS reaches macro by
switching to the *ultra-wide* lens, and only offers that when the session is
given a virtual multi-camera device. Now prefers triple → dual-wide → dual →
wide, and opts in to automatic lens switching.

- Opens on the wide lens. On a virtual device zoom factor 1.0 selects the
  ultra-wide, so the default would have been a distorted, far-too-wide frame
  labelled "1x".
- Added a 1x/2x zoom selector (shown only when the device has a real choice)
  and a torch toggle, since this is an app about writing in a dim room. The
  ultra-wide is not offered as a button — far too wide a framing for a page —
  but is still reached automatically when the phone gets close enough for
  macro, which is the only reason that lens matters here.
- Session configuration moved off the main thread, and both early-return
  paths now balance `beginConfiguration()` — they returned without
  committing, leaving the session wedged mid-configuration.
- The torch is extinguished when the camera closes.
- **Regression fix (same batch):** the first pass balanced
  `beginConfiguration()` with a function-level `defer`, which fires on
  *return* — after `startRunning()`. A session started while still inside a
  configuration block never comes up, so the camera opened to nothing. The
  configuration is now its own scope that commits before anything starts it.
- Photo dimensions are chosen after the commit, from the format that is
  actually active. Committing the preset can change the active format, and
  AVFoundation raises on an unsupported `maxPhotoDimensions` rather than
  clamping it.
- Every `unlockForConfiguration()` now sits inside its successful `do`.
  Unlocking a device that was never locked is itself a crash, and two paths
  used `try?` and then unlocked unconditionally.
- Capture and re-entry: `capturePhoto()` runs on the session queue like every
  other call touching the output, and reopening the screen resumes the
  existing session instead of rebuilding it.

**Other**

- Saving a page mutated `@Published` state from a background queue,
  publishing into SwiftUI off-main. The encode and disk write stay
  backgrounded; the state change is now on the main actor.
- Tapping a locked page in the Journal tab did nothing at all: it set the
  date the paywall would explain but never presented it.


### Added — Library
- New **Library** tab (replaces Stats in the tab order: Verg · Journal ·
  Write · Library · Settings). Black-and-white archive aesthetic — the
  only warmth on this screen is what the user's pages earned.
- **Year by Year** ledger: every year of writing with proportional bars
  and page counts.
- **Books shelf** moved here from Journal (see Journal below).
- **Days Lit heatmap**: GitHub-style contribution grid in monochrome ink
  — fixed 11pt cells, horizontally scrollable across the last 12 months,
  anchored to the newest week, month labels riding above the grid and
  Mon/Wed/Fri gutter pinned left. Written days climb white by page count;
  relit days keep their open-ring distinction, never rendered as written.
- **Stat grid**: Days Lit (always free), Total Pages, Longest Run, Time
  Reclaimed, This Week (+delta vs last week), Avg Session, Pages This
  Month, Best Day. Locked tiles redact their value and open the paywall.
- **Milestones ladder** listed in full at the bottom: 10 → 25 → 50 → 100
  → 250 → 500 → 1,000 → 2,500 → 5,000 → 10,000 → 25,000 → 50,000 →
  100,000 → 250,000 → 500,000 → 1,000,000 pages. Earned rows solid white
  with "earned", unearned show "N to go" with a thin progress underline
  on the next threshold.

### Changed — Journal
- Journal tab is now only the current journal: header ("Your Journal"),
  page-count subtitle, and the pages grid. No books shelf.
- Tab order rearranged so Write sits center: Verg · Journal · Write ·
  Library · Settings.

### Added — book customization
- Books can be renamed (40-character cap) and given a cover color from a
  seven-swatch palette (leather default, walnut, oxblood, forest, indigo,
  charcoal, gold-tan). Live cover preview in the customize sheet; also
  reachable from inside a book via Rename & Color.
- `Book.colorIndex` persists through tolerant decoding — existing books
  default to leather and keep their look.
- Long titles truncate cleanly on covers: two lines, auto-shrink, tail
  ellipsis.

### Added — auto-hiding tab bar
- On Library, scrolling down fades/slides the tab bar away; scrolling up
  brings it back. Preference-key offset reader with a top-of-page bounce
  guard. Write and Verg never hide it.

### Fixed
- Heatmap day placement: previous implementation used `LazyHGrid`
  (row-major) fed column-major data — days rendered into scrambled cells.
  Rebuilt as explicit week columns.
- Tapping a book on Library now opens its detail view (page browsing);
  previously it opened the customize sheet directly.

### Changed — timer durations
- Presets are now 5 / 10 / 15 minutes ahead of the custom MM:SS field
  (20-minute preset removed). Default remains 10 minutes.

### Changed — paywall fits one screen; onboarding closing screen
- The paywall is now two regions: a scrolling upper half (header, features,
  reviews, laurel) and a **fixed block from Yearly down** — plans, button,
  assurance and links never move. Spacing and the laurel were tightened
  until the whole thing fits without scrolling on a normal iPhone; on an SE
  the upper half scrolls behind a soft bottom fade, and the second review
  is what falls below the line.
- Feature row 3 ends "year-by-year facts."
- Onboarding's closing screen: the title dropped from `largeTitle` to
  `title` — at 34pt it wrapped to two lines and pushed the screen past the
  bottom on an SE — and "It helps others find Verg 🕯️" is back on one line.

### Changed — paywall close affordance, pricing display, copy
- Feature row 2: "Real paper progress of who you're becoming, and insights
  to prove it."
- The close X is **hidden until its corner is touched**. The 44x44 target is
  always live: first tap reveals the glyph, second dismisses, and it fades
  back out after three seconds so the screen stays uninterrupted.
- Yearly's "/mo" figure now **floors to the cent instead of rounding**:
  $59.99 ÷ 12 is $4.9992, which was rendering as $5.00. That both overstated
  the price and undercut the comparison against $7.99 monthly. Flooring can
  never claim the plan is cheaper than it actually is.
- Settings' "How to write with Verg" carries the Verg candle rather than a
  book glyph — `SettingsButtonRow` gained an opt-in `usesCandleMark`.

### Changed — the Oracle, interface feedback, Settings groups of three
- Prompts are now **the Oracle**, and a prompt is a **script**. The sheet
  draws one at a time ("Draw another"), holds your own under "Your
  scripts", and "No script" is still an explicit choice.
- The 20 built-in prompts replaced with **24 written to be thought-provoking
  but plain** — "Name the thing you keep almost doing.", "What you are
  protecting by staying busy.", "What silence usually interrupts." Still
  under the 60-character ceiling the tests enforce.
- Write screen pills no longer change colour at all; state is carried by
  the label or the icon, so the candle stays the only lit thing there.
  The Oracle pill reads "No script" / "Script set"; the Sound pill keeps
  the speaker icon and crosses it out when off.
- **Sound and haptics across the interface.** `AudioService.playUITick()`
  fires on tab switches, Settings rows and every toggle. The haptic is
  always there; the sound follows the Sound setting, so that one switch
  governs the whole interface rather than just the bells. AudioService now
  also reads that setting at launch — it previously assumed sound was on
  until Settings was opened.
- **Settings in groups of three.** Candle (duration, sound, ambience),
  Guide (how to write with Verg, the Oracle, history style), Notifications,
  Account. The Golden Age is one row that reports On/Off rather than
  appearing and disappearing with subscription state, which keeps Account
  at a stable three.
- Tab bar glass strengthened: the black tint dropped 0.72 → 0.55 so the
  material actually shows through, the specular highlight brightened, a
  counter-light added along the bottom edge, and the rim doubled in
  contrast. At the old values the blur was entirely swallowed and the pill
  read as flat.

### Changed — Settings regrouped, pill labels, paywall spacing
- Settings' Timer, Prompts and Archive sections merged into one **Candle**
  group: Duration, Sound, Ambience, Prompts, Calendar Style. They were
  three sections all describing the same thing — how a session is set up
  and recorded.
- The Golden Age row's icon is `laurel.leading`, the closest thing SF
  Symbols has to a single wheat stalk, echoing the paywall's laurel.
- Write screen: the Music pill is always the plain music note. The
  crossed-out speaker read as an error state rather than an off state —
  on/off is carried by the border, same as the other two pills.
- The Prompt pill now reads **"No prompt"** when none is set and "Prompt"
  when one is, so the row states which of the two it's in. Still two fixed
  labels rather than the prompt text, which would change the pill's width
  on every shuffle.
- Paywall spacing opened back up — section gaps 12→24pt, feature rows and
  review cards given their padding back. It no longer forces itself onto
  one screen; the upper half scrolls to be read, and the plans, button and
  links stay fixed, so nothing needed for buying is ever out of reach.

### Changed — onboarding closing screen mark
- Five gold stars replace the flickering candle, reusing the achievements'
  `AchievementStarIcon` so it's literally the same star an earned row
  carries. The component gained `size` and `phase` parameters; the five are
  staggered by 0.12s each, since starting them together made the row blink
  in lockstep rather than glimmer.

### Fixed — candle jump on pause (again)
- `TimerView` was back to `isBurning: viewModel.isRunning`; the earlier fix
  was lost when files were being edited from two places at once. Restored
  to `!viewModel.isComplete`. CandleView drops its glow and flame out of
  the layout when not burning, shrinking its rendered height by ~210pt —
  and since the candle is centred with `.position()`, that made the whole
  thing jump on pause. Pausing isn't blowing the candle out.

### Fixed — page viewer flashing while swiping a book
- The fullscreen viewer swapped each page between `FullScreenPageView` and
  a plain `Color.black` as the ±2 window slid. That changes the page's view
  identity on every swipe, so SwiftUI tore the page down and rebuilt it —
  discarding the already-decoded image held in its `@State` and flashing a
  placeholder mid-swipe.
- The window is now a parameter (`isWindowed`) rather than a branch, so
  identity is stable and only the content changes. Memory is still bounded:
  a page outside the window releases its image explicitly.

### Added — prompts on the page, and a third pill
- The chosen prompt is now saved with the page (`Session.prompt`, tolerant
  decode so older pages simply have none) and shown in the fullscreen
  viewer's metadata beneath the date and duration.
- **No prompt** is a real choice, not just an absence: a button in the
  prompt sheet, and the sheet no longer auto-shuffles on open — it used to
  silently undo that choice every time it was reopened.
- The Prompt pill always reads "Prompt". Showing the chosen prompt in it
  made the pill change width on every shuffle, shoving the whole row
  around. Its border brightens instead when a prompt is set.
- **Music** pill added beside it, toggling ambience directly (paywalled
  like the Settings row). All three pills now share one shape and split the
  row evenly.
- Settings gains a **Prompts** section opening the same library.

### Added — writing prompts
- A **Prompt** pill on the Write screen, beside the timer pill and built
  from the same capsule, border and type. It shows the current prompt
  truncated to one line — the pill is the reminder, the sheet is where a
  prompt is actually read.
- Tapping opens a sheet with the prompt set large and two buttons:
  **New prompt** shuffles, **Your prompts** opens the collection.
- 20 built-in prompts (`WritingPrompt.builtInTexts`), deliberately short —
  a prompt is a door, not a paragraph. No questions the app answers for
  you, no therapy framing. Pinned by tests: every built-in stays under 60
  characters and carries no exclamation mark.
- **Your own prompts, in folders.** Add, edit, delete, and move prompts
  between folders (or leave them loose). Deleting a folder keeps its
  prompts rather than destroying them — the button says so.
- Persisted in UserDefaults alongside sessions and books
  (`verg.customPrompts`, `verg.promptFolders`). Built-ins are never
  persisted; they're a fixed set that the shuffle always draws from.
- `WritingPrompt.next(from:after:)` is pure so the shuffle is testable
  without a view: it never repeats the current prompt unless the pool
  holds exactly one.
- New files `Core/Models/WritingPrompt.swift` and
  `Features/Prompts/PromptsView.swift`, registered in project.pbxproj via
  the xcodeproj gem (this project uses manual PBX entries).

### Changed — paywall reviews, laurel placement
- Attributions cut to bare "— Sibylla" and "— Dante". Both read fine as
  usernames, so the disclosure moved to a three-word line directly under
  the review pair: **"Not real reviews."** It renders as part of
  `reviewStack`, so the cards and the line can't be separated by a layout
  change. Do not remove it — without it these are two invented five-star
  testimonials beside a Buy button.
- The laurel moved out from below the fold to sit between the reviews and
  the Yearly row, replacing the scroll chevron. Below the fold now holds
  only the reviews on screens too short for them inline (an SE), so a
  large phone simply doesn't scroll.
- Feature copy trimmed: row 2 is "Insights alongside your entire progress
  on paper of who you're becoming."; row 3 drops "extra" before "candle
  wicks".
- Onboarding's closing screen breaks its body across two lines so the app
  name sits centred on its own: "It helps others find" / "Verg 🕯️".

### Changed — projection closing line, closing-screen mark
- The projection screen now ends on a spelled-out line: "Two hundred sixty
  pages you can hold." Computed, not fixed — 3 days a week is 156 pages
  and 7 is 364, so a hardcoded "two hundred sixty" would be wrong for two
  of the three paces. Lives on `OnboardingProjection.Result.closingLine`.
- Closing screen's mark is `CandleTabIcon` (the whole candle, with the tab
  bar's flicker loop) rather than the static `CandleFlameIcon`, and its
  body line reads "It helps others find Verg 🕯️".
- **Onboarding is purple again.** The ember pass from the previous entry
  is reverted: page dots, pace selection, ritual icons and the shared
  `Theme.Shadows.button` glow are back to `Colors.accent`. Home's button
  glow reverts with it, since it was the same token.

### Changed — paywall structure
- Three feature rows again, the third being customization; the merged
  two-row version was a five-line paragraph on an SE.
- Attributions are prefixed with an em dash — "— Sibylla of Cumae",
  "— Dante, c. 1320". The epithet and the date are back because the
  standalone "not real customers" line is gone: something on the screen
  has to mark these as historical figures rather than usernames, and
  doing it inline is shorter than a disclaimer sentence.
- The scroll chevron moved from beneath the footer to between the reviews
  and the Yearly row, pointing at the laurel that scrolls up from under
  the plans.
- A pinned-bottom variant (plans fixed, everything above scrolling) was
  tried first and reverted: on an SE it left a ~250pt scroll window for
  ~700pt of content, which clipped a review card mid-sentence against the
  Yearly row.

### Changed — onboarding copy and colour
- **Screen 2** is now "A journal without typing." over "Pen, paper, ten
  minutes.", replacing the heavy three-line "Light the candle. Write on
  paper until it burns out." The candle is the hero here and is sized
  close to how it appears on Home, since this doubles as the first look
  at the main screen.
- **Screen 3** labels tightened to the verb: "Light the candle", "Phone
  face down", "Write until the bell", "Photograph the page". Note "until
  the bell", not "until it burns out" — a candle going out is what a
  missed day means, and the metaphor shouldn't carry both.
- **Screen 6** is "One rating lights the way." over "It helps others find
  Verg." The purple heart is gone; the mark is `CandleFlameIcon`.
- Screens 1, 4 and 5 unchanged.
- **Every purple accent on these screens is now ember** (`flameOuter`):
  page dots, the pace options' selected border and checkmark, the ritual
  row icons, and the glow under Continue. On a black screen with a candle
  on it the flame should be the only source of colour.
- The Continue glow lives on the shared `Theme.Shadows.button` token, so
  **Home's "Light Candle & Begin Writing" button warms up too** — same
  reasoning, and that screen has the same candle on the same black.
- Home's primary button reads "Light Candle & Begin Writing" (was "Begin
  Writing"), and `HomeViewModel.buttonText` now reads from
  `AppStrings.Home.beginWriting` instead of hardcoding the string.

### Changed — paywall review attributions
- Cut to bare first names, "Sibylla" and "Dante". That removes the last
  inline signal that they're jokes, which makes the below-fold line
  ("Sibylla and Dante are, regrettably, not real customers.") the only
  disclosure on the screen. It is load-bearing now — noted in
  `AppStrings.Paywall.reviews`. Don't delete or soften it, and don't let
  it end up on a screen the reviews aren't on.

### Changed — the paid tier is "The Golden Age"
- Settled on **The Golden Age** (Virgil's *aurea aetas*), after a shorter
  pass through plain "Golden". Written in full with the article
  everywhere: "with The Golden Age", "Included with The Golden Age".
- Paywall CTA is the name itself — **The Golden Age**, white on a gold
  gradient button. The gradient is deliberately deeper than the app's
  ember tokens (`ctaGradient`, not `flameGradient`); white on the pale
  ember yellow failed contrast outright.
- Paywall copy rewritten: subtitle is now "Put the phone down. Light the
  candle. You owe it to yourself." Three benefit rows (journal, progress,
  the high-end features consolidated into one line), which let the
  separate "Also included" line be deleted.
- The five-star review card moved into the slack between the pitch and
  the plans, so the gap on tall screens holds something. Its content is
  **a joke, and has to stay legibly one**: Dante, dated c. 1320 and
  labelled "not a verified purchaser", in period diction. It also stops
  short of a health claim — "my soul was the better for it" rather than
  anything about mental health, which on a paywall would be a
  therapeutic promise the app can't make. A straight-faced invented
  testimonial here would be a fake review (App Store Guideline 2.3.1,
  FTC 2024 consumer-review rule); a real one pasted from App Store
  Connect is the only other acceptable content for that slot.
- `GoldenPalette` keeps its name — it's the palette of golds, internal to
  the paywall, and renaming it again buys nothing.

### Changed — the paid tier was renamed from "The Ascent"
- Renamed the subscription from **The Ascent** to **Golden**, after the
  golden bough in the *Aeneid* — the token that lets Aeneas return from
  the underworld. "The Ascent" named the climb, which is free; the name
  should sit on what's actually bought, which is the way back to pages
  you already wrote.
- Copy updated everywhere it's user-visible: paywall subtitle, Settings
  account row, locked-stat overlay ("Included with Golden."), locked
  milestones hint, access-code sheet. Written bare — "with Golden", no
  article, no "Verg Golden".
- Paywall CTA is now **"Get Golden"** (was "Begin the Ascent"). "Begin
  Golden" doesn't parse — Golden is an adjective doing proper-noun work,
  so it resists the "Begin X" shape that "Begin Writing" uses. Trial
  suffix behavior unchanged ("Get Golden — 3 days free").
- `AscentPalette` → `GoldenPalette` (internal, paywall-scoped).
- VOICE.md records the name and how to write it; GAMIFICATION.md,
  RELEASE_NOTES_2.2.md, and the sounds README follow. Historical
  changelog entries below keep saying "The Ascent" on purpose — they're
  a record of what shipped then.
- No StoreKit or RevenueCat changes: entitlement identifier and the
  `Verg_Monthly` / `Verg_Yearly` product IDs are untouched. The display
  name in App Store Connect / RevenueCat is a manual follow-up.

## [Unreleased] — build 18 (voice, terraces, and volumes — part one)

A defined narrative voice across the app's copy, a revised days-lit
milestone system with no visible tier names, a candle that visually
accumulates instead of naming a status, and a Stats page rebuilt to one
non-scrolling screen. The Volume/PDF-binding feature described in this
brief (bind the archive into a book at 150 days lit) was explicitly
deferred by the user for a later pass — nothing in this build changes
the Book/Journal data model, adds PDF export, or touches
`finishCurrentJournal`. Page-count milestone badges and weekly-goal
milestone tiers were also explicitly left untouched this pass.

### Added — voice
- All user-facing copy reviewed against four rules: imperative and
  direct, no praise for showing up (acknowledge only, no exclamation
  marks), short declaratives with no direct questions, never "I"/"we".
  Touched onboarding, the candle screen, the bell, empty states,
  milestones, missed days, the paywall, settings, and error messages.
- New real estate for the "candle went out" reference copy: the Home
  screen's zero-days-lit state now distinguishes a genuinely new user
  ("Light your candle.") from one whose candle lapsed ("The candle went
  out. Light it again."), using `longestDaysLit` — previously
  indistinguishable, both showed the same generic exclamation.
- Consolidated three independent, drifting copies of the days-lit
  status text (`CandleService`, `HomeViewModel`, `UserStats`, plus dead
  constants in `AppStrings`) into one shared
  `AppStrings.Home.daysLitText(daysLit:longestDaysLit:)`.
- Destructive-action confirmations ("Delete this page?", "Delete this
  book?", "Finish this journal?") were deliberately kept as questions —
  the idiomatic, safest iOS phrasing for something the user must
  explicitly decide — rather than forced into declaratives that could
  read as already-done.

### Changed — milestones
- Days-lit thresholds changed from 7/14/30/60/100/200/365 to
  7/14/30/50/75/100/150. Tier names ("The first terrace," … "The
  summit") replaced with plain stated numbers ("Seven days lit," …
  "One hundred and fifty days lit.") — no vocabulary the user has to
  learn. Surfaced the same way as before: a marked calendar day and one
  quiet line after the bell, no badges.

### Added — the candle changes, not a label
- `CandleDaysLitState` (`CandleView.swift`): four discrete visual states
  keyed to days lit (fresh 0–6, settling 7–29, established 30–74, deep
  75+) — wax height shrinks, wax visibly pools at the base, wax and
  flame color warm, and the flame flickers less erratically at higher
  states. Wired on the Home screen's candle only (the in-session timer
  candle keeps its existing burn-down-only behavior — `progress` and
  `daysLit` are independent dimensions). Fully procedural SwiftUI, no
  new art assets. A fifth "reset with a marker" state for after a volume
  is bound is intentionally not modeled yet — a candle past 150 days
  currently holds at the richest state rather than resetting, since
  binding isn't built.

### Changed — Stats page
- Rebuilt to a single non-scrolling screen (same `GeometryReader`-driven
  discipline as the paywall redesign), replacing the previous
  `ScrollView`. On a compact screen the This Week / locked-feature card
  is the first thing cut — the stat carousel and calendar are the core
  display and always show in full.
- **Fixed a real alignment bug**: `lockableCard`'s wrapper was adding a
  second, identical 28pt bottom padding on top of the one already baked
  into every card (`BigStatCard`/`weeklyGoalCard`/`milestoneCard`) for
  page-dot clearance — every locked card (i.e. most cards, for every
  free user) rendered at 56pt instead of 28pt, visibly misaligned
  against the always-unlocked Days Lit card. Now single-padded
  everywhere.
- **Fixed a second, separate rendering bug**: the calendar's weekday
  header (`ForEach(weekdays, id: \.self)`) silently dropped Thursday's
  and the second Saturday's labels, since `weekdays` contains duplicate
  string values ("S" and "T" each appear twice) and SwiftUI can't give
  duplicate-value views unique identity. Switched to index-based
  identity — all seven weekday letters now render.
- `CalendarView` gained a `compact` mode (smaller cells, tighter
  spacing) used automatically on short screens.
- Corners standardized to 12pt continuous across every Stats card,
  matching the paywall redesign's language (previously 16pt circular).
- Removed the last two exclamation marks in Stats ("All goal milestones
  unlocked!", "All milestones unlocked!") and shortened the locked-card
  overlay copy from "Unlock with The Ascent" to "Unlock to view."

### Changed — paywall
- Renamed "The Ascent" to **"On the Verg of Becoming"** everywhere
  (paywall title, Settings upgrade row, Stats locked-card copy).
- Replaced the animated candle-flame header mark (added in the previous
  paywall redesign) with the real Verg app icon, shown static as a
  small rounded-square icon — its own dark backdrop is contained within
  its own frame, so it reads cleanly against the paywall's light
  background. Static rather than animated since it's raster artwork,
  not a procedural flame.
- Benefit copy tightened to the new voice ("Your full archive, not just
  the last 7 days" / "Every stat. Pages, longest run, time reclaimed").

### Tests
- `TerraceTests.swift` (new): firing at each of the seven thresholds,
  boundary behavior one day early, plain-number titles with no tier
  names or exclamation marks, and passing 150 without a binding feature
  present (holds at the last milestone, doesn't crash or invent one).
- `CandleDaysLitStateTests.swift` (new): visual-state selection at
  every boundary (6→7, 29→30, 74→75), monotonic height/pool/flame
  progression, and holding at the richest state well past 150 rather
  than resetting (binding isn't built).

## [Unreleased] — build 17 (paywall redesign)

Full visual rebuild of the paywall ("The Ascent"), one screen, no
scrolling down to iPhone SE.

### Added
- `PaywallCandleLogo`: small animated candle in the paywall header,
  replacing the generic mountain icon. Reuses `FlameShape` from
  `CandleView.swift` at a slower, calmer ~2.6s flicker loop (CandleView's
  own loop is deliberately more energetic and too busy for a header
  mark). Only the flame animates — the mark itself never bounces or
  scales. Respects Reduce Motion (static flame when it's on).
- `AscentPalette`: local, light-only warm-paper palette scoped to the
  paywall screen only (`FFFCF6` background, not stark white) — the rest
  of the app stays dark by design via `Theme.swift`.
- Adaptive `isCompact` layout via `GeometryReader` — the "Also included"
  line is the one thing that gets cut on a screen too short to fit
  everything; the CTA and footer never do. Empirically, iPhone SE (the
  smallest supported size) fits everything with room to spare, so the
  cut threshold is set as a safety net below any real supported device
  rather than something SE itself should trigger.

### Fixed
- Duplicate price display: each plan row previously showed its price
  twice (once in the subtitle, once on the right). Now shown exactly
  once, right-aligned — Yearly shows its per-month equivalence, Monthly
  its plain monthly price. Trial/context text moved to the left subtitle
  only, sourced from RevenueCat's real offer text, never hardcoded.
- CTA label now correctly reflects trial eligibility, not just plan
  selection — a lapsed subscriber (not intro-offer-eligible) sees plain
  "Continue" even on Yearly, instead of falsely promising a trial they
  can't get.
- `VergProducts.storekit` had two stale bugs surfaced while testing this
  redesign: product IDs were lowercase (`verg_monthly`/`verg_yearly`)
  while `ProductIdentifiers.swift` expects exact-case `Verg_Monthly`/
  `Verg_Yearly`, so local StoreKit testing could never resolve the
  products; and pricing/trial were still the old $4.99/$60/1-month-trial
  numbers. Both corrected to $7.99/mo, $59.99/yr, 3-day trial on Yearly
  only.

### Changed
- Close button: tap target widened to the full 44×44pt HIG minimum
  (visible glyph stays the same small size), still top-right.
- Footer collapsed to a single line: Restore Purchases · Terms · Privacy.
- Corners standardized to 12pt continuous throughout this screen
  (previously 16pt circular via `Theme.CornerRadius.medium`).
- No purple, no cool gray, no glowing borders anywhere on this screen —
  audited and confirmed against `Theme.Colors.accent` and shadow usage.

## [Unreleased] — build 14 (Dante/Virgil business-model pass)

Freemium restructure, done largely autonomously per "do your best" while
the user was away — see the conversation for the judgment calls made
(relight semantics, mid-week-lapse handling, milestone-track scope cuts).

### Added
- `CandleRelight.swift`: pure, tested logic for the premium "one relight
  per rolling 7 days" mechanic. Automatic (not user-triggered), evaluated
  using current premium status at evaluation time (not historical status
  on the day of the miss). 14 tests covering every scenario asked for,
  including the exact-7-day boundary and a lapsed-mid-week subscription.
- Calendar now renders three day states: written (solid dot), relit
  (ringed amber dot — never shown as written), missed (nothing).
- `Terrace.swift`: Seven Terraces days-lit milestone track (7/14/30/60/
  100/200/365 — the summit). Quiet by design: a small auto-dismissing
  line of text after the bell, no full-screen takeover, no badges.
  Doesn't yet mark the specific day on the calendar — flagged as a known
  gap, not silently skipped.
- Onboarding screen 0: the Dante/Virgil epigraph, the only serif-face
  screen in the app, skippable, never reappears.
- `SessionGatingService.canViewPage(dated:)` — the new gate, replacing
  the photo-count gate from the prior task. Free: last 7 days of pages,
  days lit, the calendar, the ritual itself. Ascent: the rest of the
  archive, Stats (except days lit + calendar), weekly-goal milestones,
  custom timer duration, prompts, ambient sound, relights.
- Locked pages (`PageGridView`) render dimmed with a lock badge — visible,
  never hidden or deleted, tapping prompts Ascent. Locked Stats cards
  render redacted with the same treatment.

### Changed
- **Renamed streak → days lit, throughout** — UI strings and underlying
  model/property names: `UserStats.currentStreak`/`longestStreak` →
  `daysLit`/`longestDaysLit` (JSON keys unchanged for backward compat),
  `StreakService` → `CandleService`, `StreakFlameIcon` → `CandleFlameIcon`.
  Copy shifted to "the candle went out" framing — no more "streak broken."
- Saving a photographed page is unconditionally free again (reverted the
  prior task's photo-count paywall gate) — Ascent now gates *viewing*
  older pages, not saving new ones.
- Ambient audio session: `.playback` → `.ambient` category, so it
  respects the silent switch (a real gap before this pass) — the
  trade-off is it won't survive the user manually locking the phone
  mid-session (no declared background-audio mode), only staying
  foregrounded face-down, which is the app's actual common case.
- Paywall copy sells the archive/stats/relights, not a generic feature
  list; "Start Free Trial" CTA only shows when the *selected* plan
  (not just any plan) actually has a trial — Monthly has none now.
- `GAMIFICATION.md` rewritten: retired the XP/levels/quests/leagues
  roadmap, which directly contradicted the new "no badges, no points,
  gets less interesting over time" rule. Documents the three current
  progression tracks and flags that two of them (page-count, weekly-goal)
  still use pre-this-pass full-screen/badge-grid presentation that may
  want to converge on the Terrace treatment later.

### Known gaps (flagged, not hidden)
- Terraces aren't marked on the calendar yet, only announced after the bell.
- No dedicated Terraces list/detail screen (parallel to `MilestonesView`).
- Paywall is a copy/logic pass, not a full visual rebuild.
- Weekly Recap notification copy/Settings still say "streak" in a couple
  of internal-only places (comments, not user-visible strings) — swept
  the user-visible surface first given time constraints.

## Previous — build 11

### Added
- 5-screen onboarding (what Verg is, the ritual, weekly commitment,
  computed projection, rating prompt) feeding directly into the paywall —
  replaces the old 3-screen flow that never showed a paywall at all.
- `OnboardingProjection`: pure, tested arithmetic for the projection
  screen (days/week → pages/hours a year), computed per commitment.
- Weekly-goal milestone track (`WeeklyGoalMilestone`, `WeeklyGoalTracker`)
  — celebrates 1/4/12/26/52 completed weeks meeting the user's chosen
  days-per-week pace, additive alongside the existing page-count
  milestones. Surfaced in Stats as a "Weekly Goal" card once a commitment
  is set.
- `RatingPromptService`: shared `AppStore.requestReview` trigger
  (`SKStoreReviewController` fallback below iOS 18), fired from exactly
  two places — the onboarding rating-prompt screen, and after the bell on
  day 3 of an active streak. Never on cold launch, never twice a session.
- `ProductIdentifiers.swift` — single source of truth for the
  `Verg_Monthly`/`Verg_Yearly` product IDs.
- Stats tab reskin: warm gradient/glow icon treatment matching the
  milestone and Time Reclaimed reveal screens; friendlier header copy.

### Changed
- **Free tier regated**: writing (lighting the candle, the timer, the
  bell) is now always free and unlimited. The paywall only gates saving a
  page beyond the first free one — previously it blocked starting a 4th
  session entirely.
- Default timer duration is now 10 minutes (was 15), matching the app's
  own pitch copy and the projection math.
- Trial is yearly-only now — Monthly's introductory offer removed (see
  RELEASE_NOTES_2.2.md's manual-actions list for the App Store
  Connect/RevenueCat side of this).

### Removed
- `OnboardingPageView` — the old homogeneous onboarding page template,
  unused after the 5-step rebuild (each step is a bespoke view now; the
  screens don't share a common shape).

## Earlier — build 1–10 (2026-08-22, same day)

Not individually logged (this file didn't exist yet), but for reference,
this build range covers the rest of 2.2: legacy image migration + file
protection, pinch-to-zoom/pan/swipe-dismiss in the fullscreen viewer (plus
a zoom-runaway bug fix), the Time Reclaimed feature (foreground-only
writing-time tracking, full-screen post-session reveal, weekly/all-time
stats), and a real `VergTests` XCTest target (didn't exist before —
`Tests/*.swift` sat unwired to anything).
