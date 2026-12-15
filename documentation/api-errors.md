# API errors

## Declarations → Clawback

| Attribute | Message | Cause |
| --- | --- | --- |
| lead_provider_id | Enter a '#/lead_provider_id'. | When lead_provider_id is missing. |
| lead_provider_id | The '#/lead_provider_id' you have entered is invalid. | When lead provider does not exist. |
| participant_declaration_id | The declaration will or has been refunded | When declaration has been clawed back. |
| participant_declaration_id | The declaration will or has been refunded | When declaration is awaiting clawback. |
| participant_declaration_id | You cannot submit or void declarations for the <cohort year> cohort. The funding contract for this cohort has ended. Get in touch if you need to discuss this with us | When the declaration's payment statement deadline date is in the past. |
| participant_declaration_id | You cannot submit or void declarations for the <cohort year> cohort. The funding contract for this cohort has ended. Get in touch if you need to discuss this with us | When the declaration's payment statement has no output fee. |
| participant_declaration_id | You cannot submit or void declarations for the <cohort year> cohort. The funding contract for this cohort has ended. Get in touch if you need to discuss this with us | When there are no future output fee statements available. |

## Declarations → Create

| Attribute | Message | Cause |
| --- | --- | --- |
| cohort | The '#/cohort' you have entered is not associated with this participant. Change the participant's schedule to the correct cohort, or try again with a different cohort. | When training periods exist in different cohorts for the same lead provider. |
| cohort | You cannot submit declarations for the <cohort year> cohort. The funding contract for this cohort has ended. Get in touch if you need to discuss this with us. | When teacher's latest ongoing training period is in a frozen contract period and teacher is eligible for funding. |
| cohort | You cannot submit declarations for the <cohort year> cohort. The funding contract for this cohort has ended. Get in touch if you need to discuss this with us. | When teacher's latest ongoing training period is in a frozen contract period but declaration targets non-frozen. |
| cohort | You cannot submit declarations for the <cohort year> cohort. The funding contract for this cohort has ended. Get in touch if you need to discuss this with us. | When teacher's latest ongoing training period is in a frozen contract period but teacher is not eligible for funding. |
| cohort | You cannot submit or void declarations for the <cohort year> cohort. The funding contract for this cohort has ended. Get in touch if you need to discuss this with us. | When payment statement does not exist. |
| cohort | You cannot submit or void declarations for the <cohort year> cohort. The funding contract for this cohort has ended. Get in touch if you need to discuss this with us. | When payment statement is not open. |
| course_identifier | Enter a '#/course_identifier'. | When a nil teacher type is provided. |
| course_identifier | Enter a '#/course_identifier'. | When an empty teacher type is provided. |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a matching training period does not exist (different teacher type). |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a non-existent teacher type is provided. |
| declaration_date | Declaration date must be on or after the milestone start date for the same declaration type. | When contract period is 2025 or later. |
| declaration_date | Declaration date must be on or after the milestone start date for the same declaration type. | When evidenced at does not match the milestone start date. |
| declaration_date | Declaration date must be on or before the milestone date for the same declaration type. | When declaration date does not match the milestone date. |
| declaration_date | Enter a '#/declaration_date'. | When `evidenced_at` is nil. |
| declaration_date | Enter a valid RFC3339 '#/declaration_date'. | When `evidenced_at` is not a date. |
| declaration_date | Enter a valid RFC3339 '#/declaration_date'. | When `evidenced_at` is not in the correct format. |
| declaration_date | The '#/declaration_date' value cannot be a future date. Check the date and try again. | When `evidenced_at` is in the future. |
| declaration_date | This '#/declaration_date' is invalid. Check that it is in sequence with existing declaration dates for this participant. | When contract period is 2025 or later. |
| declaration_type | A declaration has already been submitted that will be, or has been, paid for this event. | When a duplicate declaration already exists. |
| declaration_type | Enter a '#/declaration_type'. | When `declaration_type` is nil. |
| declaration_type | The property '#/declaration_type' does not exist for this schedule. | When milestone does not exist. |
| declaration_type | You cannot send retained or extended declarations for participants who began their mentor training after June 2025. Resubmit this declaration with either a started or completed declaration. | When declaration type is not started or completed. |
| evidence_held | Enter an available '#/evidence_held' type for this participant. | When `evidence_type` is invalid for the given `declaration_type`. |
| lead_provider_id | The '#/lead_provider_id' you have entered is invalid. | When the `lead_provider` does not exist. |
| participant_id | This participant withdrew from this course on <datetime>. Enter a '#/declaration_date' that's on or before the withdrawal date. | When teacher withdrew before the declaration date. |
| participant_id | Your update cannot be made as the '#/participant_id' is not recognised. Check participant details and try again. | When a matching training period does not exist (different lead provider). |
| participant_id | Your update cannot be made as the '#/participant_id' is not recognised. Check participant details and try again. | When the teacher does not exist. |

## Declarations → Void

| Attribute | Message | Cause |
| --- | --- | --- |
| lead_provider_id | Enter a '#/lead_provider_id'. | When lead_provider_id is missing. |
| lead_provider_id | The '#/lead_provider_id' you have entered is invalid. | When lead provider does not exist. |
| participant_declaration_id | The declaration has already been voided. | When declaration is voided. |
| participant_declaration_id | This declaration has been clawed-back, so you can only view it. | When declaration is paid. |

## SchoolPartnerships → Create

| Attribute | Message | Cause |
| --- | --- | --- |
| cohort | The '#/cohort' you have entered is invalid. Check cohort details and try again. | When the contract period year does not exist. |
| cohort | You cannot create a partnership for a future cohort. | When the contract period has not started. |
| cohort | You cannot create this partnership as the cohort is closed. | When the contract period year is not enabled. |
| delivery_partner_id | The '#/delivery_partner_id' you have entered is invalid. Check delivery partner details and try again. | When the delivery partner does not exist. |
| lead_provider_id | Enter a '#/lead_provider_id'. | When the lead provider does not exist. |
| school_id | The '#/school_id' you have entered is invalid. Check school details and try again. Contact the DfE for support if you are unable to find the '#/school_id'. | When the school does not exist. |
| school_id | The school you have entered is currently ineligible for DfE funding. Contact the school for more information. | When the school is not eligible. |
| school_id | This school has only registered school-led participants. Contact the school for more information. | When the induction programme choice is school_led. |
| school_id | You are already in a confirmed partnership with this school for the entered cohort. | When a school partnership already exists for the lead provider and contract period. |

## SchoolPartnerships → Update

| Attribute | Message | Cause |
| --- | --- | --- |
| delivery_partner_id | The '#/delivery_partner_id' you have entered is invalid. Check delivery partner details and try again. | When the delivery partner does not exist. |
| delivery_partner_id | The entered delivery partner is not recognised to be working in partnership with you for the given cohort. Contact the DfE for more information. | When the lead provider delivery partnership does not exist. |
| delivery_partner_id | We are unable to process this request. You are already confirmed to be in partnership with the entered delivery partner. Contact the DfE for support. | When the change in delivery partner would result in a duplicate school partnership. |
| partnership | The '#/partnership' you have entered is invalid. Check partnership details and try again. | When the school partnership does not exist. |

## Teachers → ChangeSchedule

| Attribute | Message | Cause |
| --- | --- | --- |
| cohort | You cannot change a participant to this contract_period as you do not have a partnership with the school for the contract_period. Contact the DfE for assistance. | When changing contract_period_year without a school partnership. |
| cohort | You cannot move a participant to a payments frozen cohort unless they previously belonged to that cohort. | When moving to a frozen contract period where the teacher has not been before. |
| course_identifier | Enter a '#/course_identifier'. | When a nil teacher type is provided. |
| course_identifier | Enter a '#/course_identifier'. | When an empty teacher type is provided. |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a matching training period does not exist (different lead provider). |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a matching training period does not exist (different teacher type). |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a non-existent teacher type is provided. |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When the contract_period_year is not specified and the teacher_type is invalid. |
| lead_provider_id | The '#/lead_provider_id' you have entered is invalid. | When the `lead_provider` does not exist. |
| participant_id | Cannot perform actions on a withdrawn participant | When training_period is withdrawn. |
| participant_id | You cannot change this participant's schedule as they are due to start with another lead provider in the future. | When there are future training periods (for the same teacher). |
| participant_id | You cannot change this participant's schedule as they have completed their training or induction. | When teacher has completed training. |
| participant_id | You cannot change this participant's schedule. This is because the participant has a 'left' participant_status, so they are not training with you currently. | When the teacher has left. |
| participant_id | You cannot change this participant's schedule. This is because the participant has a 'left' participant_status, so they are not training with you currently. | When training_period is withdrawn. |
| participant_id | Your update cannot be made as the '#/participant_id' is not recognised. Check participant details and try again. | When the teacher does not exist. |
| schedule_identifier | Enter a valid schedule identifier. | When schedule identifier is invalid. |
| schedule_identifier | Mentors cannot be placed on a reduced schedule. Assign them to a different schedule. | When a mentor attempts to change to a reduced schedule. |
| schedule_identifier | Mentors cannot be placed on a reduced schedule. Assign them to a different schedule. | When teacher has completed training. |
| schedule_identifier | Selected schedule is already on the profile | When changing to the same schedule. |
| schedule_identifier | Selected schedule is not valid for the course_identifier | When an ECT attempts to change to a replacement schedule. |
| schedule_identifier | The change of schedule cannot be applied because a previous change of schedule and a declaration were made on the same day. Applying another change of schedule would invalidate existing declarations. Please contact DfE for assistance. | When the training period `started_on` has not yet passed and there are existing declarations. |
| schedule_identifier | The property '#/schedule_identifier' must be present and correspond to a valid schedule. | When schedule does not exist. |

## Teachers → Defer

| Attribute | Message | Cause |
| --- | --- | --- |
| course_identifier | Enter a '#/course_identifier'. | When a nil teacher type is provided. |
| course_identifier | Enter a '#/course_identifier'. | When an empty teacher type is provided. |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a matching training period does not exist (different lead provider). |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a matching training period does not exist (different teacher type). |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a non-existent teacher type is provided. |
| lead_provider_id | The '#/lead_provider_id' you have entered is invalid. | When the `lead_provider` does not exist. |
| participant_id | The '#/participant_id' is already deferred. | When teacher already deferred. |
| participant_id | The '#/participant_id' is already withdrawn. | When teacher already withdrawn. |
| participant_id | You cannot defer #/participant_id. This is because they have not been training with you for at least one day. | When training not started yet. |
| participant_id | You cannot defer or withdraw this participant today. You need to try again tomorrow as the training was recently changed for this participant. | When training started today. |
| participant_id | Your update cannot be made as the '#/participant_id' is not recognised. Check participant details and try again. | When the teacher does not exist. |
| reason | The entered '#/reason' is not recognised for the given participant. Check details and try again. | When reason is invalid. |
| reason | The entered '#/reason' is not recognised for the given participant. Check details and try again. | When reason is underscored. |

## Teachers → Resume

| Attribute | Message | Cause |
| --- | --- | --- |
| course_identifier | Enter a '#/course_identifier'. | When a nil teacher type is provided. |
| course_identifier | Enter a '#/course_identifier'. | When an empty teacher type is provided. |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a matching training period does not exist (different lead provider). |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a matching training period does not exist (different teacher type). |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a non-existent teacher type is provided. |
| lead_provider_id | The '#/lead_provider_id' you have entered is invalid. | When the `lead_provider` does not exist. |
| participant_id | The '#/participant_id' is already active. | When teacher training period is active/ongoing. |
| participant_id | The participant is recorded as having left the school. Ask the school's induction tutor to register them again. | When at school period is finished. |
| participant_id | The participant is recorded as having left the school. Ask the school's induction tutor to register them again. | When the school period finishes today, but the training period finished before today. |
| participant_id | This participant cannot be resumed because they are already active with another provider. | When there is another active/ongoing training period for the school period at a different lead provider. |
| participant_id | This participant cannot be resumed because they are already active with another provider. | When there is another active/ongoing training period that finishes in the future for the school period at a different lead provider. |
| participant_id | You cannot resume a participant on the same day they were withdrawn or deferred. Resume them tomorrow or later. | When training period has finished today. |
| participant_id | Your update cannot be made as the '#/participant_id' is not recognised. Check participant details and try again. | When the teacher does not exist. |

## Teachers → Withdraw

| Attribute | Message | Cause |
| --- | --- | --- |
| course_identifier | Enter a '#/course_identifier'. | When a nil teacher type is provided. |
| course_identifier | Enter a '#/course_identifier'. | When an empty teacher type is provided. |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a matching training period does not exist (different lead provider). |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a matching training period does not exist (different teacher type). |
| course_identifier | The entered '#/course_identifier' is not recognised for the given participant. Check details and try again. | When a non-existent teacher type is provided. |
| lead_provider_id | The '#/lead_provider_id' you have entered is invalid. | When the `lead_provider` does not exist. |
| participant_id | The '#/participant_id' is already withdrawn. | When teacher already withdrawn. |
| participant_id | You cannot defer or withdraw this participant today. You need to try again tomorrow as the training was recently changed for this participant. | When training started today. |
| participant_id | You cannot withdraw #/participant_id. This is because they have not been training with you for at least one day. | When training not started yet. |
| participant_id | Your update cannot be made as the '#/participant_id' is not recognised. Check participant details and try again. | When the teacher does not exist. |
| reason | The entered '#/reason' is not recognised for the given participant. Check details and try again. | When reason is invalid. |
| reason | The entered '#/reason' is not recognised for the given participant. Check details and try again. | When reason is underscored. |
| reason | You cannot withdraw an ECT for this reason. The ECT is not a mentor. | When ECT has a mentor-no-longer-being-mentor reason. |