---
title: View mentoring data
sidebar_position: 11
---

<div class="govuk-notification-banner" role="region" aria-labelledby="govuk-notification-banner-title" data-module="govuk-notification-banner">
  <div class="govuk-notification-banner__header">
    <h2 class="govuk-notification-banner__title" id="govuk-notification-banner-title">
      Important
    </h2>
  </div>
  <div class="govuk-notification-banner__content">
    The mentorship endpoints described in this guidance are currently available for testing in the sandbox environment only. They are not available in production.
  </div>
</div>

The mentorship endpoints allow lead providers to view mentoring information linked to early career teachers (ECTs) and mentors.

This data helps providers understand mentor relationships and determine what support a mentor may need.

## Retrieve multiple mentoring periods

Providers can use the `GET /api/training/v4/cohorts/:year/mentorships` endpoint to retrieve mentoring periods for a specific cohort.

The endpoint supports the following filters.

| Filter | Definition |
| -------- | -------- |
| `mentee_teacher_identifier` | Return only mentoring periods for the specified ECT |
| `mentor_teacher_identifier` | Return only mentoring periods for the specified mentor |
| `updated_since` | Return only mentoring periods updated since the specified date |

## Retrieve a teacher's mentoring periods

Providers can retrieve mentoring periods for a specific teacher using one of 2 endpoints, depending on the teacher's role.

These endpoints are not limited to a particular cohort.

### Retrieve an ECT's mentoring periods

The `GET /api/training/v4/ects/:teacher_identifier/mentorships` endpoint returns mentoring periods where the specified teacher is the ECT.

The endpoint supports the following filters.

| Filter | Definition |
| -------- | -------- |
| `mentor_teacher_identifier` | Return only mentoring periods for the specified mentor |
| `updated_since` | Return only mentoring periods updated since the specified date |

### Retrieve a mentor's mentoring periods

The `GET /api/training/v4/mentors/:teacher_identifier/mentorships` endpoint returns mentoring periods where the specified teacher is the mentor.

The endpoint supports the following filters.

| Filter | Definition |
| -------- | -------- |
| `mentee_teacher_identifier` | Return only mentoring periods for the specified ECT |
| `updated_since` | Return only mentoring periods updated since the specified date |

## Pagination

All 3 mentorship endpoints support pagination using the `page` and `limit` parameters.

## Which mentoring periods are returned

For an ECT training record, the endpoints return mentoring periods that are relevant to both the ECT and the provider making the request.

A mentoring period is not returned if the provider:

- never trained the ECT at that school
- stopped training the ECT before the mentoring period started

An ECT can only have one active mentoring period at a time. However, an ECT may have multiple mentoring periods throughout their training journey. Each mentoring period is returned separately and has its own status.

Providers should consider all returned mentoring periods when deciding what support a mentor may need.

## Mentoring period fields

A mentoring period represents the time an ECT and mentor were linked together.

The mentorship endpoints return the following fields.

| Field | Definition |
| -------- | -------- |
| `id` | Unique identifier for the mentoring period |
| `started_on` | Date the mentoring period started |
| `finished_on` | Date the mentoring period ended. This will be `null` for a current mentoring period |
| `updated_at` | Date and time the mentoring period was last updated |
| `school_urn` | URN of the school where the ECT is being mentored |
| `mentor_trn` | Teacher reference number (TRN) for the mentor |
| `mentee_trn` | Teacher reference number (TRN) for the ECT |
| `mentee_id` | Identifier for the ECT participant. This matches the `id` returned by the participant endpoint |
| `mentor_id` | Identifier for the mentor participant. This matches the `mentor_id` returned by the participant endpoint |
| `mentor_email` | Email address recorded for the mentor during the mentoring period |
| `mentor_full_name` | Name recorded for the mentor during the mentoring period |
| `mentorship_status` | Indicates whether a mentor requires access to a provider's platform to support an ECT |
| `mentorship_status_reason` | Explains why a mentoring period has a particular status |

## Mentorship statuses

The `mentorship_status` and `mentorship_status_reason` fields help providers understand what support a mentor may need.

### No access required

A mentoring period with a `mentorship_status` of `no_access_required` means the mentor does not require access to a provider's platform to support the ECT.

This status is used when the `mentorship_status_reason` is `mentorship_expired` or `ect_finished_training_with_provider`.

| Status | Status reason | Definition |
| -------- | -------- | -------- |
| `no_access_required` | `mentorship_expired` | The mentor no longer requires access to the provider's platform to support the ECT because the mentoring period has ended |
| `no_access_required` | `ect_finished_training_with_provider` | The mentor no longer requires access to the provider's platform to support the ECT because the ECT has finished training with the provider |

A mentor may still require access to a provider's platform if they have another current mentoring period supporting a different ECT. Providers should consider all mentoring periods returned for a mentor before deciding what access the mentor requires.

### Available to train

A mentoring period with a `mentorship_status` of `available_to_train` means the mentor has ongoing or future training with the provider making the request.

Providers can use participant and participant declaration data to understand more about that training.

| Status | Status reason | Definition |
| -------- | -------- | -------- |
| `available_to_train` | `available_to_train` | The mentor has ongoing or future training with the provider |

### Access and support only

A mentoring period with a `mentorship_status` of `access_and_support_only` means the mentor requires access to a provider's platform to support the ECT.

The value in `mentorship_status_reason` explains why the mentor has this status.

A mentor may have multiple mentoring periods with different statuses. Providers should consider all mentoring periods returned for a mentor when deciding what support or platform access the mentor requires.

| Status reason | Definition |
| -------- | -------- |
| `completed_training` | The mentor has completed ERO, ECF or ECTP training, including mentors who are considered fully trained even if they did not receive all 6 ECF declarations |
| `mentor_training_elsewhere` | The mentor is currently training with a different provider |
| `mentor_not_currently_training` | The mentor has not completed training and is not currently training with a provider, but may resume training in the future |
| `no_known_training` | The mentor is not known to have trained with any provider while at the school and is not considered to have completed training |

A provider may want a mentor with a status reason of `mentor_training_elsewhere` to train with them instead. To do this, they need to ask the school’s induction tutor to sign in to Register early career teachers and change the mentor’s lead provider. Once this change has been made, the mentor’s training details will be updated and made available to the provider through the API.

If a mentor has a status reason of `mentor_not_currently_training`, the provider can resume the mentor's training using the `PUT /resume` endpoint. Before doing this, the provider should check that the mentor is visible in the `GET /participants` response and has a status of deferred or withdrawn.
