# Request a refund on a paid job

**What shipped:** a customer with a paid or in-progress booking can tap "Request refund", give a
reason, and both sides then see "Refund under review". Branch `feature/paid-refund-request`, stacked
on `feature/booking-flow-gaps` (PR #8). Needs the API change on the branch of the same name
(workshop-backend); **release the API first**.

## Why
Paid bookings could not be cancelled, and the only dispute path needed the artisan to mark the job
complete.

## How

| Area | Decision |
|---|---|
| Entry point | "Request refund" on the customer's ongoing card (paid / in progress only). |
| Honesty | The dialog says the team reviews it, it is not guaranteed (refund or pay the artisan), it cannot be withdrawn here, and the artisan sees the reason. |
| Reason | Required, 10 to 500 characters, trimmed (same validator as completion disputes). |
| Under review | `status == disputed` and `dispute_type == refund_request`. The type alone is not enough: a refunded booking keeps it. |
| Customer | Notice on the card and in the detail sheet; payment badge "Payment on hold". |
| Artisan | The job stays under Upcoming with a "Refund under review" tag, no directions or start. Job detail shows the notice and reason instead of actions. |
| Completion disputes | Unchanged wording and lists. |
| Failures | A refusal shows the server's message. A lost connection or 5xx says we could not confirm it was sent. Both re-read the list. |
| Push taps | `refund_requested` opens artisan jobs; `refund_request_received` opens the client home. |

## What's involved
- `features/bookings/`: model (`disputeType`, `canRequestRefund`, `isRefundUnderReview`), data
  source, repository, provider, `bookings_page.dart`, `artisan_jobs_page.dart`, job cards,
  `widgets/request_refund_dialog.dart`, `widgets/refund_review_notice.dart`.
- `features/artisan_home/presentation/pages/job_detail_page.dart`.
- `core/services/push_notification_service.dart`.
- The detail sheet now scrolls, so the notice cannot overflow it.

## Verification
`test/features/bookings/refund_request_test.dart` (8 tests); `flutter analyze` clean;
`test/features/bookings` and `test/features/artisan_home` pass. **Not run on a device or
simulator**, and no push was delivered to a device.

## Operate / roll back
No config. Revert the commit.

## Follow-ups
- The typed reason is lost if sending fails.
- Artisans still do not see completion-disputed jobs in their lists (unchanged).
