# SOP: artisan reviews, Verified Pro badge, rating prompt, booking preferences

PR: `feature/reviews-badge-onboarding` into `main`. API side: workshop-backend#25 (`has_review`).
Deploy the API first; without it the app still works, but "Reviewed" is not remembered after a restart.

## What shipped
1. Artisans read their reviews (rating, comment, date, their own reply) on **My Reviews**: from the
   dashboard, the profile menu, or the "New review" notification.
2. Verified artisans see **Verified Pro** on their dashboard and profile.
3. Confirming a job opens the rating form once, with "Not now". "Reviewed" comes from the server.
   The "How did your job go?" notification opens the rating screen for that job.
4. Customers get a skippable step at sign-up for usual budget and preferred time, which prefills the
   booking forms.

## Why
Requirement gaps against the PRD: artisans saw only an average, never the badge on their own screens;
the rating prompt and the budget / schedule onboarding step did not exist.

## How
| Decision | Why | Rejected |
|---|---|---|
| Badge follows `is_verified` | Same source customers see | `verification_status` |
| The prompt is tied to the confirm action | It can only happen once per job, so no "already asked" flag | A stored flag and a prompt on launch |
| A rating screen at `/rate-booking?booking_id=` | The push needs a target that works from a cold start | Opening a tab and a dialog from the push |
| Preferences in `SharedPreferences`, keyed by user id | The API has no fields; no migration | New columns |
| "Skip" stores nothing | The forms keep their old defaults | Storing empty preferences |
| Reviews screen reuses `ReviewItemWidget` | Artisans can report an abusive review from it too | A second review card |

Time slots used: Morning 09:00, Afternoon 13:00, Evening 17:00.

Also changed on the way: review dates show local time (they showed UTC, here and on the public
profile), a long review date no longer overflows its row, and the budget sheet title wraps.

## What's involved
- `features/artisan_profile/`: `my_reviews_page.dart`, `my_reviews_provider.dart`,
  `my_reviews_tile.dart`, `review_item_widget.dart`
- `features/bookings/`: `rate_booking_page.dart`, `review_dialog.dart` (moved out of
  `bookings_page.dart`), `review_submission_provider.dart`, `hasReview` on the booking model
- `features/booking/`: `booking_preferences*.dart`, prefill in the instant and schedule forms
- `core/`: two routes plus `bookingPreferences`, push targets for `review_request` and
  `review_received`, `VerifiedProBadge`

## Verification
`flutter analyze` clean. Widget tests: `review_prompt_test`, `my_reviews_page_test`,
`verified_pro_test`, `booking_preferences_test`, `push_notification_route_test`, and the existing
booking, bookings, profile, artisan and core folders. Not run on a simulator or device; tapping a real
push is not verified.

## Operate / roll back
No config. Revert the commit. Stored preferences are ignored by older builds.

## Follow-ups
- Preferences cannot be edited after sign-up (that belongs with the Phase 2 settings page).
- Artisans can read but not write replies from the app (`PATCH /reviews/{id}/respond` exists).
- A saved time that has already passed today still needs the customer to pick another day, as the
  old 10:00 default did.
