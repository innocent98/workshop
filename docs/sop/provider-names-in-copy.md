# Provider names removed from user-facing text

**What shipped:** the identity-verification and earnings screens no longer name Dojah or Paystack. Branch `fix/provider-names-in-copy`.

**Why:** the owner tried the staging APK on a phone. The verify screen said "Verify with Dojah", described a "verification partner" and had a note about where the NIN and selfie go. The earnings screen said "Bank transfer via Paystack". Customers should not see which provider sits behind a screen, and the verification is by NIN.

**What changed (text only, no behaviour):**
| Screen | Before | After |
|---|---|---|
| Verify identity | intro about NIN, selfie and partner; button "Verify with Dojah"; note "NIN and selfie go to Dojah" | "Verify your identity with your NIN. You can keep taking jobs while we check."; button "Verify identity"; note removed |
| Verification offer (sign-up) | "NIN and a quick live selfie" | "your NIN" |
| Verified state | "NIN ending in 1234" | "NIN ending in 1234" (unchanged) |
| Pending state, error `provider_error` | "the Dojah window", "our verification partner" | "the verification window", "complete the check" |
| Support FAQ "How does artisan verification work?" | NIN, selfie, Dojah, last 4 digits kept | NIN, optional; provider sentence removed |
| Earnings | "Bank transfer via Paystack" | "Bank transfer" |

**Files:** `lib/features/verification/presentation/pages/verify_identity_page.dart` (also deletes `_TrustNote`), `verification_offer_page.dart`, `widgets/verification_state_views.dart`, `domain/verification_error_messages.dart`, `lib/features/support/data/mock_support_data.dart`, `lib/features/bookings/presentation/pages/earnings_page.dart`; test `test/features/verification/verify_identity_page_test.dart` now asserts no "Dojah" or "verification partner" text.

**Verification:** `flutter analyze` clean, format clean, `test/features/verification` and `test/features/support` pass. Not looked at on a device.

**Not changed:** code names (`DojahWidgetLauncher` etc.), the backend, and `docs/frontend-api-documentation.md`, which is developer documentation. The camera-permission message still says "live selfie", which is what the widget asks for.

**Roll back:** revert the squash commit; nothing else depends on it.

**Follow-ups:** the Dojah widget itself shows its own branding inside its window; that is not ours to change.

**Update 2026-12-15:** BVN was briefly mentioned and then removed again; verification is NIN only (PR `fix/nin-only-wording`).
