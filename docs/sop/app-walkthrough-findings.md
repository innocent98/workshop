# SOP: App walkthrough findings A1-A7 (branch `fix/app-walkthrough-findings`)

**What shipped:** fixes for the app defects found walking the app on an iOS simulator against staging on 2026-12-14. PR: see `gh pr view` for this branch. No backend changes.

## Defects and fixes

| # | Defect | Root cause | Fix |
| --- | --- | --- | --- |
| A1 | "Continue with Google" crashed the app | `ios/Runner/Info.plist` had no URL scheme. GoogleSignIn raises a native exception for that, which Dart cannot catch. | Added `CFBundleURLTypes` with the `REVERSED_CLIENT_ID` from `GoogleService-Info.plist`. A 5xx from the backend's Google endpoint now shows "Google sign-in is not available right now. Please sign in with your email and password." |
| A2 | Sign-up without a photo left an account that could not log in; "About" was never sent | `register/profile` was only called when a photo was picked. | `completeProfile(userId, bio, imageFile)` always completes registration; photo and bio are optional parts. If the reply is lost or login fails after completion, a retry gets the backend's "registration step is no longer available" and signs in instead; a failed sign-in shows its own error. Other refusals are shown as sent, without a login attempt. |
| A2 (review) | New Google users were sent home instead of the profile step, so `register/profile` was never called and the draft stayed in secure storage | The router treats `profilePicture` like a login screen and Google accounts are already signed in. It now stays open while a sign-up draft for that account exists. |
| A3 | A stuck "pending" identity check had no way out and claimed to be running | The pending view had no action. | "Start again" with a confirmation that says it uses one attempt (backend `start` supersedes the old one). Hidden when no attempts remain. Copy no longer says the check is running. |
| A4 | "Ignore Budget" bookings showed ₦0 - ₦0 and Accept failed | A 0-0 budget means "no budget", but Accept asked for an amount inside it. | `ArtisanBooking.acceptStep` sends such bookings to price negotiation (or says it is waiting for the client). `formatBudget` shows "No budget given". |
| A5 | Job dates shown in UTC | `job_date` was parsed and displayed without conversion. | `.toLocal()` where the API response is parsed, so every job date is covered. |
| A6 | Accepted, unpaid booking labelled "ONGOING JOB · In progress" | The card had one label for every status. | Accepted: "ACCEPTED / Awaiting payment". Paid: "PAID JOB / Ready to start". In progress: "ONGOING JOB / In progress". |
| A7 | Earnings title and services sheet under the status bar; "Upload pciture"; OTP boxes dropped fast input; phone field hidden behind Continue | No `SafeArea`; typo; one `TextField` per digit moved focus too late; a fixed footer took the space the keyboard left. | `SafeArea` / `useSafeArea`; typo fixed; one shared `OtpCodeField` (a single hidden field over six boxes); Continue scrolls with the form when space runs out. |

## Decisions
- **No backend change for a no-photo sign-up.** `user_id` is the only required part of `register/profile`, also after backend PR #19.
- **One OTP field, not six.** Fixing focus hopping between six fields would keep the race. Paste and iOS one-time-code autofill also work now.
- **Negotiation dialog moved** from the job detail page to `lib/features/bookings/presentation/widgets/negotiation_dialog.dart`, so the jobs list and artisan home use the same one.
- **5xx only** is replaced on Google sign-in; 4xx messages from the backend are still shown as sent.

## Verification
- `flutter analyze`: no issues. Touched-area tests run locally; CI runs the full suite.
- New tests: `test/core/config/ios_url_scheme_test.dart`, `test/core/widgets/otp_code_field_test.dart`, `test/features/artisan_home/ongoing_job_card_test.dart`, `test/features/auth/{complete_registration,google_sign_in_error,personal_information_keyboard}_test.dart`, `test/core/routes/google_sign_up_routing_test.dart`, `test/features/bookings/{job_date_timezone,no_budget}_test.dart`, four cases in `test/features/verification/verify_identity_page_test.dart`.

**Simulator (staging):** first checks on an iPhone 17 Pro by the author; the signed-in checks on an iPhone 17 at `95a56e4`.

| Item | Result |
| --- | --- |
| A1 Google prompt opens, no crash | Verified up to the iOS "wants to use google.com" prompt, then cancelled. No Google sign-in was done. |
| A2 sign-up without a photo (email client) | Verified: account marked complete, "About" saved, no photo. Google sign-up is covered by tests only. |
| A3 stuck identity check | Verified: "Start again" asks first and reopens Dojah; with the camera refused it says the attempt was not used. No ID was submitted. |
| A4 no-budget booking | Verified: "No budget given", and Accept opens price negotiation (nothing sent). |
| A5 local dates | Verified on the client's bookings and the artisan's requests. |
| A6 job labels | "Accepted / Awaiting payment" verified. The paid and in-progress labels need a payment: tests only. |
| A7 OTP, phone field, Earnings title, services sheet | Verified. |

## Operate / roll back
Revert the PR. No migrations, no new dependencies. A new native build is needed for the Info.plist change (hot restart does not pick it up).

## Follow-ups
- A Google user who closes the app on the last step goes straight home at the next launch and never completes it (code reading; older than this PR).
- Accounts already left incomplete cannot log in and cannot register again ("Email already registered"). Needs a backend or support step.
- Review dates (`review_item_widget.dart`) and the notification date fallback (`notifications_page.dart`) still show UTC.
- Google sign-in end to end needs a Firebase service account on staging.
- The backend may accept an agreed amount of 0 on a 0-0 booking; the app no longer offers it.
- The sign-up password field's hint text looks like a real password.
