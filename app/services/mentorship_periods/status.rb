module MentorshipPeriods
  class Status
    attr_reader :mentorship_period, :lead_provider_id, :status, :reason

    def initialize(mentorship_period:, lead_provider_id:)
      @mentorship_period = mentorship_period
      @lead_provider_id = lead_provider_id
    end

    def call
      @status, @reason = status_and_reason
      self
    end

  private

    def status_and_reason
      return %w[no-access-required mentorship-expired] if mentorship_period.finished?
      return %w[no-access-required ect-finished-training-with-provider] if ect_finished_training_with_lead_provider?
      return %w[access-and-support-only completed-training] if mentor_completed_training?
      return %w[available-to-train available-to-train] if mentor_training_with_lead_provider?
      return %w[access-and-support-only mentor-training-elsewhere] if current_or_future_mentor_training_periods.any?
      return %w[access-and-support-only mentor-not-currently-training] if mentor_training_periods.any?

      %w[access-and-support-only no-known-training]
    end

    def ect_finished_training_with_lead_provider?
      ect_training_periods_with_lead_provider = mentorship_period.mentee.training_periods.select { it.framework_agreement&.lead_provider_id == lead_provider_id }
      ect_training_periods_with_lead_provider.any? && ect_training_periods_with_lead_provider.all?(&:finished?)
    end

    def mentor_training_periods = mentorship_period.mentor.training_periods

    def current_or_future_mentor_training_periods = mentor_training_periods.reject(&:finished?)

    def mentor_completed_training? = mentorship_period.mentor.teacher.mentor_became_ineligible_for_funding_on.present?

    def mentor_training_with_lead_provider?
      current_or_future_mentor_training_periods.any? { it.framework_agreement&.lead_provider_id == lead_provider_id }
    end
  end
end
