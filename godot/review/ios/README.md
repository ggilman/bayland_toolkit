# iOS side of the review module

`BaylandReview.gdip` here is the plugin descriptor each game copies to its `ios/plugins/`, with
`plugins/BaylandReview=true` in its iOS export preset. It names
`review/bin/ios/bayland_review.{debug,release}.xcframework`, built from `../ios_src/` by
`bash ../ios_src/build.sh` on a Mac (against `~/godot-src/4.7.2`, the engine version the games
use, with an iOS template built once).

The plugin has the Android one's singleton name, `requestReview()` and `review_finished(ran)`,
so `BaylandStoreReview` needs no change. It calls StoreKit's
`SKStoreReviewController requestReviewInScene:` (the Objective-C form of
`AppStore.requestReview(in:)`) in the game's window scene and emits `review_finished(true)`, or
`false` when there's no window scene.

Apple shows the sheet at most three times in 365 days. It always shows in debug builds (without
submitting anything) and never in TestFlight builds. Checked in Mineoku on the iPhone simulator,
2026-12-04.
