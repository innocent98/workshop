# SOP: Account editing and email change (branch `feature/account-editing`)

**What shipped:** clients can edit name, phone and bio; artisans' edits now stick and validate; both
can change their email. PR: see `gh pr view` for this branch. Needs the backend branch of the same
name (`docs/fe-integration-guide-account-editing.md` there is the contract).

## Why

PRD "Profile Management". Clients had no edit screen. For artisans, a cleared bio was silently kept,
and the profile page read phone and email from the cached sign-in data, so an edited number could be
shown stale and saved back over the new one. There was no email change.

## How

| Area | Change |
|---|---|
| Client edit | `features/client_profile/presentation/pages/client_profile_edit_page.dart` |
| Email change | `features/profile/presentation/pages/change_email_page.dart`: address and password (or Google), then the code |
| Profile page | "Edit Profile" for clients; the Email row opens the change screen |
| Artisan data | `ArtisanProfile` carries `email` and `phoneNumber` from the server |
| Placeholder phone | Google accounts' generated `g...` number shows as "Not added yet" and is never pre-filled |
| Session | `authProvider.updateUser(user, token:)` stores the replacement token; `AuthInterceptor` ignores a 401 for a token that has since been replaced. Both screens run inside `AuthSessionService.replacingToken`, so a 401 arriving before the new token is judged afterwards. They read what they need before the request, so closing the screen cannot lose the token |
| Push | A replacement token re-registers the device, because the change drops the account's push registrations |
| Change password | The dialog stores the returned token, so this device stays signed in while others are signed out |
| Sign-out during a change | `AuthSessionService.session` changes when a session ends (sign-out, forced logout, deletion). `updateUser` requires the session the request started in and stores nothing if it has ended or a sign-out is in progress, so a late answer cannot sign the device back in. Covered by `sign_out_during_token_replacement_test.dart` and `session_end_test.dart` |
| Name lock | A verified artisan's name is read-only with "Contact support to change your name"; it is neither validated nor sent |

## Decisions

- The app cannot know in advance that an account is Google-only, so it follows the delete-account
  dialog: send without a password, and switch to Google on `reauth_required`.
- Failure copy states whether anything changed; a dropped connection while confirming says the
  outcome is unknown.

## Verification

Widget and unit tests in `test/features/profile/` and
`test/core/network/auth_interceptor_stale_token_test.dart`; `flutter analyze` clean. Not run on a
device or simulator, and Google re-authentication was not exercised against Firebase.

## Operate / roll back

Deploy the backend first: the change-email screen needs the new endpoints. Rolling the app back
needs nothing on the backend.
