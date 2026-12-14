# Booking flow gaps

**What shipped:** job address on both booking forms, artisan filters and sorting,
unavailable artisans blocked in the app, a "Schedule Service" button on the
customer home, and the chosen location applied to every artisan list.
Branch `feature/booking-flow-gaps`. Needs the API change on the branch of the
same name (workshop-backend PR #22).

## Why

- Bookings were sent with hardcoded Lagos coordinates, or a "lat, lng" string as
  the address, when nothing better was known.
- The API supported filtering and sorting that the app never exposed.
- A location chosen on the search screen did not reach the home or
  All artisans lists.
- The PRD asks for a "Schedule Service" quick button.

## How

| Area | Decision |
|---|---|
| Job address | Required, 5 to 500 characters, prefilled from the chosen or saved address. A bare coordinate pair is never prefilled. |
| Job coordinates | Chosen location; else the saved profile point while the address is still the saved one; else real device GPS; else the saved point. With none, nothing is sent and the customer is told. |
| Directions | The artisan's "Get Direction" uses the typed job address; coordinates only when it is empty (owner decision 2026-12-14). |
| Coverage radius | Clearing the field on the profile edit page removes the limit. The radius is sent only when edited, flagged `service_radius_edited`. |
| List origin | Chosen location, then real device GPS, then saved profile, then the default area (lists only, and the header says so). |
| Unavailable artisans | Lists already exclude them (API). The profile shows a notice and disables both buttons; the forms show the same notice and the API's refusal message. |
| Filters | Verified only, hourly rate range, minimum rating; sort by distance, rating, price, reply time. No "available only": the API always excludes unavailable artisans. |
| Schedule Service | Home button, then categories, then results; picking an artisan opens the scheduling form. |
| Ordering | The API's order is kept. All artisans shows its Nearby / Farther groups only when sorting by distance. |

The artisan profile edit page no longer pre-fills a radius of 10 when none is
set, so saving does not add a limit the artisan did not choose.

When the API refuses an unavailable artisan, the profile and every artisan list
are refreshed (`refresh_unavailable_artisan.dart`).

## What's involved

| Path | Change |
|---|---|
| `lib/features/booking/` | `domain/job_location.dart`, `widgets/job_address_field.dart`, both booking pages, datasource error mapping |
| `lib/features/search/` | `ArtisanFilters`, request parameters, `service_location_provider.dart`, list providers, `artisan_filter_bar.dart` |
| `lib/features/search_result/` | Results page, `pick_service_location.dart` |
| `lib/features/client_home/` | Home button, location line, All artisans filters, schedule mode |
| `lib/features/artisan_profile/` | Availability on the public profile |
| `lib/features/bookings/`, `artisan_home/` | `job_directions.dart`, used by both "Get Direction" buttons |
| `lib/features/profile/` | Radius clearing, hint, validation |
| `lib/core/` | `address_text.dart`, routes (`?mode=schedule`), session reset |

## Verification

- `flutter analyze` clean; format check on changed files.
- New tests: `test/features/booking/`, `test/features/search/`,
  `test/features/artisan_profile/artisan_availability_test.dart`,
  `test/features/profile/artisan_radius_edit_test.dart`,
  `test/features/bookings/job_directions_test.dart`, run with the
  existing booking, search, artisan profile and session tests.
- Not run on a simulator or device.

## Operate / roll back

Release after the API change is deployed. Against the old API the filters still
work apart from the fixes listed in the API SOP, and unavailable artisans can
still be booked. Roll back by reverting the merge; there is no local data change.

## Follow-ups

- The small map on the artisan's job screen is still drawn from the job
  coordinates, so it can differ from a typed address until there is a map or
  address picker.
- The API returns at most 100 artisans per list; there is no paging in the app.
- Editing a pending request for an artisan who has since become unavailable is
  refused; the original request is kept.
