# SOP: Support FAQ answers, email support and the sign-up verification offer

**What shipped:** FAQ answers open in the app, support can be reached by email as well as WhatsApp,
new artisans are offered identity verification at the end of sign-up, and two new customer pushes open
the customer home. Branch `feature/support-onboarding-push` into `main`.

## Why

Requirement gaps: tapping a FAQ opened WhatsApp although the answers were already in the app, there
was no email option, and verification (PRD: part of artisan sign-up) was only reachable from Profile.

## How

| Area | Decision | Where |
|---|---|---|
| FAQ | Tap expands the answer. No per-category limit; the "See all" WhatsApp link is gone | `features/support/presentation/` |
| FAQ copy | Rewritten against the app and API (table below) | `features/support/data/mock_support_data.dart` |
| Talk to Support | "Chat on WhatsApp" (dialer fallback) and "Email us". If nothing opens, the number or address is shown; the address can be copied | `support_page.dart`, `core/constants/support_contact.dart` |
| Android | `SENDTO mailto` added to `<queries>`, placed last so it does not collide with the call/WhatsApp entries | `AndroidManifest.xml` |
| Sign-up | Artisans go to `/auth/verify-identity-offer` after the profile step. "Verify now" opens the existing Dojah screen; skipping it or leaving it both continue to the location step. Clients are unchanged | `verification_offer_page.dart`, `profile_picture_page.dart` |
| Push tap | `payment_confirmed` and `review_request` open `/client-home` | `push_notification_service.dart` |

Answers that were wrong or misleading before:

| Question | Now says |
|---|---|
| Cancel a booking | Only before payment; afterwards contact support |
| Available for Payout | "Total Earnings (All)" is withdrawn plus available, not pending money |
| Request payout | Client confirmation or 24 hours, minimum ₦5,000 |
| Disputes | 24 hour window; support releases or refunds |
| Verification | BVN or NIN, optional (screens no longer name the provider; see provider-names-in-copy.md) |

The 24 hours and ₦5,000 mirror the API settings `COMPLETION_DISPUTE_WINDOW_HOURS` and
`MIN_PAYOUT_NGN`. Change the copy if those change.

## Verification

`test/features/support/`, `test/features/verification/verification_offer_page_test.dart`,
`test/features/auth/complete_registration_test.dart`,
`test/core/routes/google_sign_up_routing_test.dart`, `test/core/services/`; `flutter analyze` clean.
Not run on a device or simulator.

## Operate / roll back

No config or package changes. Revert the PR.

## Follow-ups

- Check on a phone: the mail app opening, and the camera step after sign-up.
- `support@workchop.app` must be a mailbox that receives mail.
- The "Booking Problems" style category cards still open WhatsApp.
