---
title: How to prepare for the 2026 to 2027 academic year
sidebar_position: 1
---

Guidance on what we plan to do for current and existing cohorts, and what this means for lead providers.

## The 2023 and 2024 cohorts will remain open

We are not closing the 2023 cohort until all cohorts related to ECF close. This is different to how we closed 2021 and 2022 cohorts.

We expect to close the 2023 cohort in 2027. We’ll let lead providers know when we’ve confirmed the date.

### What this means for lead providers

Lead providers should continue to do what they’ve been doing for the 2023 and 2024 cohorts. They need to make sure that they can manage 4 open cohorts at one time.

If lead providers continue to train and make declarations for partially trained ECTs or mentors, they need to make sure participants are on an extended schedule. Lead providers will need to move participants onto an extended schedule if they are not already. 

If lead providers are assigned 2023 participants, they’ll need to partner with the school for the 2023 cohort to be able to train and declare against them.

If lead providers are unable to offer training to participants, they need to tell the school to partner with another provider. 

## We are not archiving participants in the 2023 cohort

We are not archiving any participants, even if they have no declarations.

### What this means for lead providers

If an ECT first registered in the 2023 cohort but did not engage with training, lead providers will need to update their cohort and schedule to reflect the ECT is starting training in the 2026 cohort.

If a mentor was first registered in the 2023 cohort, did not engage with training or was subsequently assigned to a new ECT, lead providers will need to update their cohort and schedule to reflect the mentor is starting training in the 2026 cohort. 

## We are not closing off partially trained mentors in the 2023 cohort

Partially trained mentors, if they continue to be trained, can be declared against in the 2023 cohort.

### What this means for lead providers

Lead providers must make sure any mentors that they continue to train are:

* put on an extended schedule
* compliant with the fully trained mentor guidance and any additional guidance they’ve been given by their contract manager 

Lead providers should check with contract managers if they’re uncertain.

## Mentor completion dates and additional training

Usually, a mentor’s eligibility for additional training will be determined if they have a completion date or not.

### Some mentors with completion dates are available for additional training

Some mentor data might be returned with a populated mentor funding end date (`mentor_funding_end_date`) and reason (`mentor_ineligible_for_funding_reason`) in GET participant responses. These mentors could still be eligible for additional funded training. 

This is because as part of closing the 2021 and 2022 cohorts in the digital service, all mentors without a completion reason had to be marked with the started-not-completed reason.

Where a mentor has this completion reason, lead providers should check their own records to confirm that the mentor had not previously been assigned to an ECT for 2 or more years in the past before they were last withdrawn. 

A 2021 or 2022 cohort mentor is considered fully trained and not eligible for further training if either they:

* had more than 2 years’ access to funded training while assigned to one or more ECTs
* were never withdrawn during that time

If a mentor has had fewer than 2 years’ access to funded training before they were last withdrawn, they may be eligible for additional training. This is dependent on the number of paid declarations.

#### Mentors in the 2021 or 2022 cohorts previously registered with a different lead provider

A mentor in the 2021 or 2022 cohort may be re-registered with a lead provider, or assigned to one of their ECTs. If the lead provider cannot view the mentor in GET participants, or cannot confirm how many declarations were previously submitted, they should:

1. Check that there’s an expression of interest set to ‘true’ in GET schools, and that there’s no existing partnership for that school and cohort in GET partnerships.
2. Check whether the mentor’s details can be found in GET participants, GET unfunded mentors or GET mentorships.
3. Contact the DfE product team. They’ll confirm how many declarations the mentor has (none, one, or more than one) and which cohort the mentor will be moved to.
4. Create a partnership for the relevant school and cohort, if one does not already exist.

#### Mentors in the 2021 or 2022 cohorts with no declarations who are restarting with the same lead provider

If these mentors have had less than 2 years’ access to training materials, they’re eligible to restart training under the ECTPM contract from 2025 onwards. 

If lead providers can confirm these criteria, they can use the API to transfer the mentor into the current cohort and declare against them.

#### Mentors in the 2021 or 2022 cohorts with one declaration who are restarting with the same lead provider

These mentors should continue to train on either programme in the 2021 or 2022 cohort as applicable. Declarations cannot be submitted over the API and must be submitted manually to contract managers.

Training status can be set back to ‘active’ if needed.

#### Mentors in the 2021 or 2022 cohorts with more than one declaration who are restarting with the same lead provider

These mentors are eligible for a maximum of 3 additional declarations, if this will not exceed 6 paid declarations in total. Lead providers should refer to guidance shared by the contract management team and should check with them if they’re uncertain. 

This training will be paid from their ECF cohort. Further declarations cannot be submitted over the API and must be submitted manually to contract managers. 

#### Mentors who’ve moved from the 2021 to 2024 cohort with no declarations 

Lead providers can self-serve the mentor cohort transfer and make declarations over the API. 

#### Mentors who’ve moved from the 2021 to 2024 cohort with one declaration

Lead providers can self-serve the mentor cohort transfer. Before doing so, declarations made by other lead providers should be voided. Providers should contact DfE Digital Engagement if they need help to void the declaration. 

#### Mentors who’ve moved from the 2021 to 2024 cohort with more than one declaration 

Mentors should continue on the 2024 cohort. 

#### Mentors in the 2023 or 2024 cohort with no declarations

Lead providers can self-serve the mentor cohort transfer and make declarations over the API. 

#### Mentors in the 2023 or 2024 cohort with one declaration 

Lead providers can self-serve the mentor cohort transfer. Before doing so, declarations made by other lead providers should be voided. Providers should contact DfE Digital Engagement if they need help to void the declaration. 

#### Mentors in the 2023 or 2024 cohort with more than one declaration 

Mentors should continue on the 2023 or 2024 cohort as applicable. 

### Some mentors without completion dates are not eligible for additional training

Some mentor data might be returned with an unpopulated mentor funding end date (`mentor_funding_end_date`) and reason (`mentor_ineligible_for_funding_reason`) in GET participant responses. However, they could still be ineligible for additional funded training.

This is because it’s possible 2023 and 2024 cohort mentors without a completion reason may still have met one of the contract management definitions of being a fully trained mentor.

If a lead provider can confirm that a mentor has had more than 2 years’ access to funded training without having been withdrawn, they are considered fully trained and not eligible for further training.

Lead providers should check with contract managers if they’re uncertain.  

## 2026 cohort opening

We’ll email lead providers by the end of June to let them know registration is open. We expect it to open on 15 June. Any participants starting their training from 1 June 2026 will be assigned to the cohort.

To ensure that participants are not put onto the wrong schedule or cohort, we’ll block participant registrations, including transfers, between 1 June and 14 June. 

Lead providers can self-serve using the API to change a registered participant’s cohort to 2025 if needed. 

The 2026 opening will be like previous openings but with some differences. 

### Partnerships

In the new service, schools can select a lead provider if they do not have one or where there’s been a change to the provider. If they do this, an ‘expression of interest’ (EOI) will be generated and set to ‘true’, and school induction tutor details populated.

These details will be available to the selected lead provider over the API with GET schools. This means that lead providers can set up training more efficiently.  

Lead providers will be able to create partnerships as soon as the cohort opens, regardless of if the school has registered any ECTs or mentors with them yet. 

Schools can also reuse partnerships from any previous cohort where a partnership was in place. Lead providers will not need to create new ones. 

Lead providers can find out more about partnerships in our [create, view and update partnerships guidance](https://www.register-early-career-teachers.education.gov.uk/api/docs/training/guidance/guidance-for-lead-providers/create-view-and-update-partnerships). 

### Sharing data with delivery partners

Delivery partners no longer have direct access to DfE ECT and mentor data. Lead providers will now be responsible for sharing data with delivery partners for all cohorts.

### Prepare systems for 2026

We encourage lead providers to make sure their systems and processes will work with the 2026 cohort. This will mean that they’ll be able to receive and submit data for these cohorts, for example on GET participants and GET declarations.

## Support

Lead providers can use [resources for release](https://register-ects-service-manual.education.gov.uk/resources-for-release/).

Lead providers can direct schools to email continuing-professional-development@digital.education.gov.uk if they have problems with the service.
