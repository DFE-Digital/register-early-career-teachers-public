class AppropriateBodyPeriod < ApplicationRecord
  enum :body_type, {
    local_authority: "local_authority",
    national: "national",
    teaching_school: "teaching_school",
    teaching_school_hub: "teaching_school_hub"
  }, validate: {
    message: "Must be local authority, national, teaching school hub or teaching school"
  }

  def self.body_type_associations
    [:teaching_school_hub, :national_body, :local_authority, { provisioning_school: :gias_school }]
  end

  def self.current_or_latest_by_name(names)
    with_display_name_in(names)
      .group_by(&:display_name)
      .transform_values do |periods|
        periods.find { it.range.cover?(Date.current) } || periods.max_by(&:started_on)
      end
  end

  include Interval

  # Associations
  belongs_to :dfe_sign_in_organisation, primary_key: :uuid, inverse_of: :appropriate_body_period
  belongs_to :provisioning_school, optional: true, class_name: "School"
  belongs_to :teaching_school_hub, optional: true
  belongs_to :national_body, optional: true
  belongs_to :local_authority, optional: true

  has_many :region_awards,
           class_name: "Region::Award",
           inverse_of: :appropriate_body_period,
           dependent: :destroy
  has_many :regions, through: :region_awards
  has_many :lead_schools, -> { distinct }, through: :region_awards, source: :lead_school
  has_many :pending_induction_submissions
  has_many :induction_periods, inverse_of: :appropriate_body_period
  has_many :events
  has_many :oauth_authorizations, class_name: "API::OAuth::Authorization", dependent: :destroy
  has_many :unclaimed_ect_at_school_periods,
           -> { unclaimed_by_school_reported_appropriate_body },
           class_name: "ECTAtSchoolPeriod",
           foreign_key: :school_reported_appropriate_body_id
  has_many :claimed_ect_at_school_periods,
           -> { claimed_by_school_reported_appropriate_body },
           class_name: "ECTAtSchoolPeriod",
           foreign_key: :school_reported_appropriate_body_id
  has_many :last_chosen_by_schools,
           -> { includes(:gias_school) },
           class_name: "School",
           foreign_key: :last_chosen_appropriate_body_id,
           inverse_of: :last_chosen_appropriate_body

  # Scopes
  scope :active, -> { where.not(dfe_sign_in_organisation_id: nil) }
  scope :inactive, -> { where(dfe_sign_in_organisation_id: nil) }
  scope :overlapping_in_the_same_teaching_school_hub, ->(period) {
    teaching_school_hub
      .where(teaching_school_hub_id: period.teaching_school_hub_id)
      .where.not(id: period.id)
      .overlapping_with(period)
  }

  DISPLAY_NAME_SQL = <<~SQL.squish.freeze
    COALESCE(appropriate_body_periods.name,
             teaching_school_hubs.name,
             national_bodies.name,
             local_authorities.name,
             gias_schools.name)
  SQL

  scope :with_display_names, -> { eager_load(*body_type_associations) }
  scope :with_display_name, ->(name) {
    with_display_names.where(Arel.sql("#{DISPLAY_NAME_SQL} = :name"), name:)
  }
  scope :with_display_name_in, ->(names) {
    with_display_names.where(Arel.sql("#{DISPLAY_NAME_SQL} IN (?)"), names)
  }
  scope :ordered_by_display_name, -> {
    with_display_names.order(Arel.sql(DISPLAY_NAME_SQL), :id)
  }
  scope :matching_display_name, ->(term) {
    with_display_names
      .where(Arel.sql("#{DISPLAY_NAME_SQL} ILIKE :term"), term: "%#{sanitize_sql_like(term)}%")
  }

  # Normalizations
  normalizes :name, with: -> { it.squish.presence }

  # Validations
  validates :started_on, presence: true
  with_options if: -> { persisted? && will_save_change_to_body_type? } do
    validate :last_chosen_by_compatible_schools
    validate :reported_by_compatible_schools
  end

  validate :name_is_unique_among_overlapping_periods, unless: :teaching_school?

  validate :name_is_not_a_teaching_school_hub_name

  validate :covering_induction_periods, if: -> { persisted? && induction_periods.any? }

  # Teaching School Hub or Teaching School
  with_options if: :provisioning_school do
    validate :no_overlapping_periods_for_same_provisioning_school
  end

  # National Body
  with_options if: :national? do
    validates :national_body, presence: true
    validates :provisioning_school, absence: true
    validates :teaching_school_hub, absence: true
    validates :local_authority, absence: true
  end

  # Teaching School Hub
  with_options if: :teaching_school_hub? do
    validates :teaching_school_hub, presence: true
    validates :provisioning_school, presence: true
    validates :national_body, absence: true
    validates :local_authority, absence: true
    validate :started_on_or_after_teaching_school_hub_body_introduced
    validate :name_is_required_if_the_hub_operates_multiple_appropriate_bodies

    # Only TSH AB periods are validated against school dates because TS ABs are acknowledged
    # to be of limited value to the service and not worth correcting historical data for.
    #
    validate :started_on_or_after_provisioning_school_opened
    validate :finished_on_or_before_provisioning_school_closed
  end

  # Teaching School
  with_options if: :teaching_school? do
    validates :provisioning_school, presence: true
    validates :national_body, absence: true
    validates :teaching_school_hub, absence: true
    validates :local_authority, absence: true
    validates :finished_on, presence: true
    validate :started_on_or_after_teaching_school_body_introduced
    validate :started_on_or_before_teaching_school_body_retired
    validate :finished_on_or_before_teaching_school_body_retired
  end

  # Local Authority
  with_options if: :local_authority? do
    validates :local_authority, presence: true
    validates :national_body, absence: true
    validates :teaching_school_hub, absence: true
    validates :provisioning_school, absence: true
    validates :finished_on, presence: true
    validate :started_on_or_after_local_authority_body_introduced
    validate :started_on_or_before_local_authority_body_retired
    validate :finished_on_or_before_local_authority_body_retired
  end

  # @return [String] AppropriateBodyPeriod#name is an override to the associated body
  def display_name
    name.presence ||
      teaching_school_hub&.name ||
      national_body&.name ||
      local_authority&.name ||
      provisioning_school&.name
  end

  def short_name = display_name.parameterize

  def active? = dfe_sign_in_organisation_id.present?
  def compatible_with_independent_schools? = national? || teaching_school_hub?
  def compatible_with_state_funded_schools? = teaching_school_hub?

  # @return [Array<Region::Award>]
  def active_region_awards = region_awards.select(&:active?)

private

  def last_chosen_by_compatible_schools
    schools_with_incompatible_last_choice = last_chosen_by_schools.in_gias_schools.where(
      gias_schools: { type_name: incompatible_school_types }
    )

    return unless schools_with_incompatible_last_choice.exists?

    errors.add(:body_type, "must be allowed for every school that last chose this appropriate body")
  end

  def reported_by_compatible_schools
    incompatible_periods = ECTAtSchoolPeriod.current_or_future
      .where(school_reported_appropriate_body_id: id)
      .joins(school: :gias_school)
      .where(gias_schools: { type_name: incompatible_school_types })

    return unless incompatible_periods.exists?

    errors.add(:body_type, "would make the school-reported appropriate body invalid for a current or future ECT at school period")
  end

  def incompatible_school_types
    independent_types = compatible_with_independent_schools? ? [] : GIAS::Types::INDEPENDENT_SCHOOLS_TYPES
    state_funded_types = compatible_with_state_funded_schools? ? [] : GIAS::Types::STATE_SCHOOL_TYPES

    independent_types + state_funded_types
  end

  def name_is_not_a_teaching_school_hub_name
    return if name.blank?
    return unless TeachingSchoolHub.exists?(name:)

    errors.add(:name, "is used by a teaching school hub.")
  end

  def name_is_unique_among_overlapping_periods
    return if display_name.blank? || started_on.blank?
    return if invalid_date_order?

    overlapping_periods = self.class.overlapping_with(self)
    overlapping_periods = overlapping_periods.excluding(self) if persisted?

    return unless overlapping_periods.with_display_name(display_name).exists?

    errors.add(:name, "is already in use.")
  end

  def name_is_required_if_the_hub_operates_multiple_appropriate_bodies
    return if teaching_school_hub_id.blank? || started_on.blank?
    return if invalid_date_order?

    overlapping_periods = self.class.overlapping_in_the_same_teaching_school_hub(self)
    return unless overlapping_periods.exists?

    if name.blank?
      errors.add(:name, "Another active appropriate body in the teaching school hub exists, choose a name.")
    elsif overlapping_periods.where(name: nil).exists?
      errors.add(:base, "Give the overlapping appropriate body a name before adding another.")
    end
  end

  def covering_induction_periods
    return if range.nil?
    return if induction_periods.all? { it.range.nil? || range.cover?(it.range) }

    errors.add(:base, "Date range does not cover all the induction periods")
  end

  def siblings
    return self.class.none if provisioning_school_id.nil?

    self.class.where(provisioning_school_id:).excluding(self)
  end

  def no_overlapping_periods_for_same_provisioning_school
    return if started_on.blank?

    overlap_validation(name: "appropriate body")
  end

  def started_on_or_after_local_authority_body_introduced
    return if started_on.blank?

    introduced_on = ::LocalAuthority::ACTED_AS_APPROPRIATE_BODY_DATES[:introduced_on]
    return if started_on >= introduced_on

    errors.add(:started_on, "Local authority appropriate bodies must start on or after #{introduced_on.to_fs(:govuk)}")
  end

  def finished_on_or_before_local_authority_body_retired
    return if unfinished?

    retired_on = ::LocalAuthority::ACTED_AS_APPROPRIATE_BODY_DATES[:retired_on]
    return if finished_on <= retired_on

    errors.add(:finished_on, "Local authority appropriate bodies must finish on or before #{retired_on.to_fs(:govuk)}")
  end

  def started_on_or_before_local_authority_body_retired
    return if started_on.blank?

    retired_on = ::LocalAuthority::ACTED_AS_APPROPRIATE_BODY_DATES[:retired_on]
    return if started_on <= retired_on

    errors.add(:started_on, "A local authority appropriate body must start on or before #{retired_on.to_fs(:govuk)}")
  end

  def started_on_or_after_teaching_school_hub_body_introduced
    return if started_on.blank?

    introduced_on = ::TeachingSchoolHub::ACTED_AS_APPROPRIATE_BODY_DATES[:introduced_on]
    return if started_on >= introduced_on

    errors.add(:started_on, "Teaching school hub appropriate bodies must start on or after #{introduced_on.to_fs(:govuk)}")
  end

  def started_on_or_after_teaching_school_body_introduced
    return if started_on.blank?

    introduced_on = ::School::ACTED_AS_APPROPRIATE_BODY_DATES[:introduced_on]
    return if started_on >= introduced_on

    errors.add(:started_on, "Teaching school appropriate bodies must start on or after #{introduced_on.to_fs(:govuk)}")
  end

  def finished_on_or_before_teaching_school_body_retired
    return if unfinished?

    retired_on = ::School::ACTED_AS_APPROPRIATE_BODY_DATES[:retired_on]
    return if finished_on <= retired_on

    errors.add(:finished_on, "Teaching school appropriate bodies must finish on or before #{retired_on.to_fs(:govuk)}")
  end

  def started_on_or_before_teaching_school_body_retired
    return if started_on.blank?

    retired_on = ::School::ACTED_AS_APPROPRIATE_BODY_DATES[:retired_on]
    return if started_on <= retired_on

    errors.add(:started_on, "Teaching school appropriate bodies must start on or before #{retired_on.to_fs(:govuk)}")
  end

  def started_on_or_after_provisioning_school_opened
    return if started_on.blank? || provisioning_school.blank?

    opened_on = provisioning_school.opened_on
    return if opened_on.blank?
    return if started_on >= opened_on

    errors.add(:started_on, "The start date cannot be earlier than the school opened (#{opened_on.to_fs(:govuk)})")
  end

  def finished_on_or_before_provisioning_school_closed
    return if unfinished? || provisioning_school.blank?

    closed_on = provisioning_school.closed_on
    return if closed_on.blank?
    return if finished_on <= closed_on

    errors.add(:finished_on, "The end date cannot be later than the school closed (#{closed_on.to_fs(:govuk)})")
  end
end
