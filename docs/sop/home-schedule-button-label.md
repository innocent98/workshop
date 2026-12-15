# Home "Schedule" button label

**What shipped:** the outlined button next to "Book Service" on the customer home screen now reads "Schedule" (was "Schedule Service"). Branch `fix/home-schedule-button`.

**Why:** on the owner's phone "Schedule Service" did not fit beside "Book Service" and was cut to "Schedule Ser...".

**How:** shorter label, so it fits at normal and larger font sizes without shrinking text. Alternative rejected: a smaller font, which makes the two buttons look different. The button still opens the same scheduling flow.

**Files:** `lib/features/client_home/presentation/pages/client_home_page.dart`. The "Schedule Service" button on an artisan's profile is a different, wider button and is unchanged.

**Verification:** `flutter analyze` and format clean; artisan profile tests pass. There is no test for the home page, so the fit is judged from the owner's screenshot, not run on a device.

**Roll back:** revert the commit.
