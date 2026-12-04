class Event < ApplicationRecord
  include APIReactions

  EVENT_TYPES = %w[
    active_lead_provider_created
    active_lead_provider_deleted
    admin_data_fix
    bulk_upload_completed
    bulk_upload_started
    delivery_partner_created
    delivery_partner_name_changed
    framework_agreement_created
    framework_agreement_deleted
    import_from_dqt
    induction_extension_created
    induction_extension_deleted
    induction_extension_updated
    induction_period_closed
    induction_period_deleted
    induction_period_opened
    induction_period_reopened
    induction_period_updated
    oauth_authorization_created
    otp_account_locked
    otp_account_unlocked
    lead_provider_api_token_created
    lead_provider_api_token_revoked
    lead_provider_delivery_partnership_added
    lead_provider_delivery_partnership_removed
    school_partnership_created
    school_partnership_reused
    school_partnership_updated
    school_partnership_recreated
    school_eligibility_changed
    school_user_signs_in
    school_induction_tutor_confirmed
    school_induction_tutor_updated
    school_opened
    school_closed
    school_changed
    school_merged
    statement_adjustment_added
    statement_adjustment_deleted
    statement_adjustment_updated
    teacher_ect_first_became_eligible_for_training_reset
    teacher_email_address_updated
    teacher_working_pattern_updated
    teacher_school_start_date_updated
    teacher_training_programme_updated
    teacher_training_lead_provider_updated
    teacher_fails_induction
    teacher_funding_eligibility_set
    teacher_imported_from_trs
    teacher_induction_status_reset
    teacher_name_updated_by_trs
    teacher_name_updated_by_user
    teacher_passes_induction
    teacher_registered_as_ect
    teacher_left_school_as_ect
    teacher_ect_at_school_period_deleted
    teacher_mentor_at_school_period_deleted
    teacher_ect_at_school_period_moved_school
    teacher_ect_at_school_periods_merged
    teacher_mentor_at_school_period_moved_school
    teacher_mentor_at_school_periods_merged
    teacher_registered_as_mentor
    teacher_left_school_as_mentor
    teacher_starts_being_mentored
    teacher_starts_mentoring
    teacher_starts_training_period
    teacher_finishes_training_period
    teacher_finishes_being_mentored
    teacher_finishes_mentoring
    teacher_mentorship_period_removed
    teacher_trs_attributes_updated
    teacher_trs_deactivated
    teacher_trs_not_found
    teacher_trs_merged
    teacher_trn_replaced
    teacher_trs_induction_end_date_updated
    teacher_trs_induction_start_date_updated
    teacher_trs_induction_status_updated
    teacher_schedule_assigned_to_training_period
    teacher_defers_training_period
    teacher_resumes_training_period
    teacher_registration_undone
    teacher_merged
    teacher_withdraws_training_period
    teacher_changes_schedule_training_period
    teacher_training_period_contract_period_changed
    teacher_training_periods_merged
    teacher_mentorship_periods_merged
    teacher_declaration_voided
    teacher_declaration_awaiting_clawback
    teacher_declaration_created
    teacher_declaration_eligible
    teacher_declaration_payable
    teacher_declaration_paid
    teacher_declaration_clawed_back
    teacher_appropriate_body_changed
    mentor_completion_status_change
    training_period_assigned_to_school_partnership
    dfe_user_created
    dfe_user_updated
    dfe_user_deleted
    statement_authorised_for_payment
    statement_marked_payable
    contract_period_added
    contract_period_updated
    statement_created
    statement_updated
    statement_deleted
    schedule_added
    schedule_deleted
    milestone_added
    milestone_deleted
    contract_created
    contract_updated
    contract_deleted
    band_added
    band_updated
    band_deleted
    api_oauth_authorization_code_exchanged
    api_oauth_access_token_revoked
    api_client_created
    api_client_updated
    api_client_secret_rotated
  ].concat(API_REACTION_EVENT_TYPES).freeze

  belongs_to :author, class_name: "User"
  belongs_to :user
  belongs_to :teacher
  belongs_to :school
  belongs_to :appropriate_body_period

  # providers
  belongs_to :framework_agreement
  belongs_to :lead_provider
  belongs_to :delivery_partner
  belongs_to :lead_provider_delivery_partnership
  belongs_to :school_partnership
  belongs_to :schedule

  # extensions
  belongs_to :induction_extension

  # periods
  belongs_to :ect_at_school_period
  belongs_to :induction_period
  belongs_to :mentor_at_school_period
  belongs_to :mentorship_period
  belongs_to :training_period
  belongs_to :contract_period

  # statements
  belongs_to :statement
  belongs_to :statement_adjustment, class_name: "Statement::Adjustment"

  # bulk uploads
  belongs_to :pending_induction_submission_batch

  belongs_to :declaration

  # OAuth client
  belongs_to :oauth_client, class_name: "API::OAuth::Client"

  validates :heading, presence: true
  validates :happened_at, presence: true
  validates :event_type, presence: true, inclusion: { in: EVENT_TYPES }

  validate :check_author_present

  scope :earliest_first, -> { order(happened_at: "asc") }
  scope :latest_first, -> { order(happened_at: "desc", id: "desc") }
  scope :happened_on_or_before, ->(date) { where(happened_at: ..date) }
  scope :happened_on_or_after, ->(date) { where(happened_at: date..) }
  scope :with_event_type, ->(type) { where(event_type: type) }
  scope :event_type_starts_with, ->(prefix) { where(arel_table[:event_type].matches("#{prefix}%")) }

  def payload_as(payload_class) = payload_class.new(self)

private

  def check_author_present
    return if author_type.in?(%w[system lead_provider_api appropriate_body_api])
    return if author_id.present? || author_email.present?

    errors.add(:base, "Author is missing")
  end
end
