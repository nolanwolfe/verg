# How I built this

Verg is my iPhone app for journaling on paper. It is live on the App Store. I built it by directing Claude Code. Claude is co-author on most commits in this repo, and I want that visible.

## The problem

I wanted a journal that got me off the phone. Light a candle, set the phone face down, write by hand until the bell, then capture the page. Verg keeps the page, dated, on the device. There is no account.

## My role

I am a film producer, photographer, and visual designer. I set the product and the look.

I kept Verg a ritual, not a game. `VOICE.md` bans streak language, badges, and hype. A missed day is "the candle went out." I retired an earlier roadmap of XP and quests. The heatmap counts in gold, not GitHub green, because it is counting candles.

I owned the store listing. The description says what Verg is, in the active voice. I cut prices from the copy because Apple already shows them. I kept "Capture the page," matching the app.

[CONFIRM: which of these product and design calls started as your idea, and which started as a Claude suggestion you accepted or rejected?]

## What Claude Code did

Claude wrote most of the Swift, tests, changelog, and first drafts of the listing. On `main`, 148 of 188 commits carry a Claude co-author line. A few commits are authored as Claude, including the RevenueCat pin that unblocked the Xcode Cloud archive. I reviewed the work and ran the device checks a simulator cannot do.

## Decisions and tradeoffs

The page format is the clearest one. An early landscape crop assumed an open notebook. A session is one page, and the phone is held upright, so 2.2 moved to portrait 3:4. Photos are stored whole and framed when shown, so a later crop cannot destroy the original.

I kept a custom paywall instead of RevenueCat's hosted screen, so the offer could stay in Verg's voice. RevenueCat still runs the subscription.

Writing was always free. In the 2.3 work on this repo, the ritual itself became free — any timer length, ambience — and The Golden Age sells the archive past seven days, the deeper stats, and one relight a week.

Access codes that had sat in this public repository in plain text were rotated. The repo now stores only salted hashes.

App Store work included privacy links, restore purchases, and auto-renewal terms under the buy button.

## Shipping it

The App Store listing is live. This repository is at version 2.3, build 49. The public listing still shows 2.2 as the latest release. Device testing for 2.2 is recorded as finished on 26 August 2026. The site is [verg.app](https://verg.app).

[CONFIRM: has 2.3 been submitted, and is it in review, rejected, or still unreleased?]

## What I'd do next

The changelog still flags Dynamic Type as unfinished. The access-code comments say the real fix is server-side checks.

[CONFIRM: what you actually want to do next.]
