module Events
  class InvalidAuthor < StandardError; end
  class NotPersistedRecord < StandardError; end
  class NoInductionPeriod < StandardError; end

  class Record
    RELATIONSHIPS = %i[
      user
      teacher
      school
      appropriate_body_period
      framework_agreement
      lead_provider
      delivery_partner
      lead_provider_delivery_partnership
      school_partnership
      schedule
      induction_extension
      ect_at_school_period
      induction_period
      mentor_at_school_period
      mentorship_period
      training_period
      contract_period
      statement
      statement_adjustment
      pending_induction_submission_batch
      declaration
      oauth_client
    ].freeze

    attr_reader :author,
                :event_type,
                :heading,
                :body,
                :happened_at,
                :school,
                :induction_period,
                :teacher,
                :appropriate_body_period,
                :induction_extension,
                :ect_at_school_period,
                :mentor_at_school_period,
                :training_period,
                :mentorship_period,
                :schedule,
                :school_partnership,
                :lead_provider,
                :delivery_partner,
                :pending_induction_submission_batch,
                :framework_agreement,
                :lead_provider_delivery_partnership,
                :statement,
                :statement_adjustment,
                :declaration,
                :user,
                :modifications,
                :metadata,
                :zendesk_ticket_id,
                :contract_period,
                :band,
                :oauth_client

    def initialize(
      author:,
      event_type:,
      heading:,
      happened_at:,
      body: nil,
      school: nil,
      induction_period: nil,
      teacher: nil,
      appropriate_body_period: nil,
      induction_extension: nil,
      ect_at_school_period: nil,
      mentor_at_school_period: nil,
      training_period: nil,
      mentorship_period: nil,
      schedule: nil,
      school_partnership: nil,
      lead_provider: nil,
      delivery_partner: nil,
      pending_induction_submission_batch: nil,
      framework_agreement: nil,
      lead_provider_delivery_partnership: nil,
      statement: nil,
      statement_adjustment: nil,
      declaration: nil,
      user: nil,
      modifications: nil,
      metadata: nil,
      zendesk_ticket_id: nil,
      contract_period: nil,
      band: nil,
      oauth_client: nil
    )
      @author = author
      @event_type = event_type
      @heading = heading
      @body = body
      @happened_at = happened_at
      @school = school
      @induction_period = induction_period
      @teacher = teacher
      @appropriate_body_period = appropriate_body_period
      @induction_extension = induction_extension
      @ect_at_school_period = ect_at_school_period
      @mentor_at_school_period = mentor_at_school_period
      @training_period = training_period
      @mentorship_period = mentorship_period
      @schedule = schedule
      @school_partnership = school_partnership
      @lead_provider = lead_provider
      @delivery_partner = delivery_partner
      @pending_induction_submission_batch = pending_induction_submission_batch
      @framework_agreement = framework_agreement
      @lead_provider_delivery_partnership = lead_provider_delivery_partnership
      @statement = statement
      @statement_adjustment = statement_adjustment
      @declaration = declaration
      @user = user
      @modifications = DescribeModifications.new(modifications).describe
      @metadata = metadata || modifications
      @zendesk_ticket_id = zendesk_ticket_id
      @contract_period = contract_period
      @band = band
      @oauth_client = oauth_client
    end

    def record_event!
      check_relationship_attributes_are_persisted
      Event.transaction { build_event.tap(&:save!).tap { Reactor.dispatch(it) } }
    end

    def build_event = Event.new(**attributes)

    # Induction Period Events

    def self.record_induction_period_opened_event!(author:, appropriate_body_period:, induction_period:, teacher:, modifications:)
      fail(NoInductionPeriod) unless induction_period

      event_type = :induction_period_opened
      happened_at = induction_period.started_on
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} was claimed by #{appropriate_body_period.display_name}"

      new(event_type:, author:, appropriate_body_period:, teacher:, induction_period:, heading:, happened_at:, modifications:).record_event!
    end

    def self.record_induction_period_closed_event!(author:, appropriate_body_period:, induction_period:, teacher:)
      fail(NoInductionPeriod) unless induction_period

      event_type = :induction_period_closed
      happened_at = induction_period.finished_on
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} was released by #{appropriate_body_period.display_name}"

      new(event_type:, author:, appropriate_body_period:, teacher:, induction_period:, heading:, happened_at:).record_event!
    end

    def self.record_induction_period_updated_event!(author:, modifications:, induction_period:, teacher:, appropriate_body_period:, happened_at: Time.zone.now)
      event_type = :induction_period_updated
      heading = "Induction period updated by admin" if author.dfe_user?
      heading = "Induction period updated by appropriate body" if author.appropriate_body_user?

      new(event_type:, modifications:, author:, appropriate_body_period:, induction_period:, teacher:, heading:, happened_at:).record_event!
    end

    def self.record_induction_period_deleted_event!(author:, modifications:, teacher:, appropriate_body_period:, body: nil, zendesk_ticket_id: nil, happened_at: Time.zone.now)
      event_type = :induction_period_deleted
      heading = "Induction period deleted by admin"

      new(event_type:, modifications:, author:, appropriate_body_period:, teacher:, heading:, happened_at:, body:, zendesk_ticket_id:).record_event!
    end

    # Teacher Status Events

    def self.record_undo_registration_event!(author:, teacher:, reason:, happened_at: Time.zone.now)
      event_type = :teacher_registration_undone
      heading = "Teacher #{teacher.id} registration was undone"
      body = "Teacher registration was undone. Reason: #{reason}"

      new(event_type:, author:, teacher:, heading:, body:, happened_at:).record_event!
    end

    def self.record_teacher_trn_merged_event!(author:, source:, destination:, happened_at: Time.zone.now)
      event_type = :teacher_merged
      source_name = Teachers::Name.new(source).full_name
      destination_name = Teachers::Name.new(destination).full_name

      new(
        event_type:,
        author:,
        teacher: destination,
        heading: "Records were merged into #{destination_name} from #{source_name}",
        happened_at:,
        body: <<~BODY.squish
          Records were merged in from #{source_name}
          (participant #{source.api_id}, teacher #{source.id}), which was then deleted.
          Destination: #{destination_name} (TRN #{destination.trn}, participant #{destination.api_id}, teacher #{destination.id}).
        BODY
      ).record_event!
    end

    def self.record_teacher_trn_replaced_event!(teacher:, author:, old_trn:, new_trn:, happened_at: Time.zone.now)
      event_type = :teacher_trn_replaced

      heading = TransitionDescription.for("trn", from: old_trn, to: new_trn)
      metadata = { old_trn:, new_trn: }

      new(event_type:, author:, teacher:, heading:, happened_at:, metadata:).record_event!
    end

    def self.record_teacher_passes_induction_event!(author:, appropriate_body_period:, induction_period:, ect_at_school_period:, mentorship_period:, training_period:, teacher:, body: nil, zendesk_ticket_id: nil)
      fail(NoInductionPeriod) unless induction_period

      event_type = :teacher_passes_induction
      happened_at = induction_period.finished_on
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} passed induction by admin" if author.dfe_user?
      heading = "#{teacher_name} passed induction by #{appropriate_body_period.display_name}" if author.appropriate_body_user?

      new(event_type:, author:, appropriate_body_period:, teacher:, induction_period:, ect_at_school_period:, mentorship_period:, training_period:, heading:, happened_at:, body:, zendesk_ticket_id:).record_event!
    end

    def self.record_teacher_fails_induction_event!(author:, appropriate_body_period:, induction_period:, ect_at_school_period:, mentorship_period:, training_period:, teacher:, body: nil, zendesk_ticket_id: nil)
      fail(NoInductionPeriod) unless induction_period

      event_type = :teacher_fails_induction
      happened_at = induction_period.finished_on
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} failed induction by admin" if author.dfe_user?
      heading = "#{teacher_name} failed induction by #{appropriate_body_period.display_name}" if author.appropriate_body_user?

      new(event_type:, author:, appropriate_body_period:, teacher:, induction_period:, ect_at_school_period:, mentorship_period:, training_period:, heading:, happened_at:, body:, zendesk_ticket_id:).record_event!
    end

    def self.record_teacher_induction_status_reset_event!(author:, appropriate_body_period:, teacher:, happened_at: Time.zone.now)
      event_type = :teacher_induction_status_reset
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} was unclaimed"

      new(event_type:, author:, appropriate_body_period:, teacher:, heading:, happened_at:).record_event!
    end

    # Teacher TRS Events

    def self.teacher_name_changed_in_trs_event!(old_name:, new_name:, author:, teacher:, appropriate_body_period: nil, happened_at: Time.zone.now)
      event_type = :teacher_name_updated_by_trs
      heading = TransitionDescription.for("name", from: old_name, to: new_name)
      metadata = { old_name:, new_name: }

      new(event_type:, author:, appropriate_body_period:, teacher:, heading:, happened_at:, metadata:).record_event!
    end

    def self.teacher_name_updated_by_user_event!(old_name:, new_name:, author:, teacher:, happened_at: Time.zone.now)
      event_type = :teacher_name_updated_by_user
      heading = TransitionDescription.for("name", from: old_name, to: new_name)
      metadata = { old_name:, new_name: }

      new(event_type:, author:, appropriate_body_period: nil, teacher:, heading:, happened_at:, metadata:).record_event!
    end

    def self.teacher_induction_status_changed_in_trs_event!(old_induction_status:, new_induction_status:, author:, teacher:, appropriate_body_period: nil, happened_at: Time.zone.now)
      event_type = :teacher_trs_induction_status_updated
      heading = TransitionDescription.for("induction_status", from: old_induction_status, to: new_induction_status)

      new(event_type:, author:, appropriate_body_period:, teacher:, heading:, happened_at:).record_event!
    end

    def self.teacher_imported_from_trs_event!(author:, teacher:, appropriate_body_period: nil, happened_at: Time.zone.now)
      event_type = :teacher_imported_from_trs
      heading = "Imported from TRS"

      new(event_type:, author:, appropriate_body_period:, teacher:, heading:, happened_at:).record_event!
    end

    def self.teacher_trs_attributes_updated_event!(author:, teacher:, modifications:, happened_at: Time.zone.now)
      event_type = :teacher_trs_attributes_updated
      heading = "TRS attributes updated"

      new(event_type:, author:, modifications:, teacher:, heading:, happened_at:).record_event!
    end

    def self.teacher_imported_from_dqt_event!(author:, teacher:, body:, happened_at: Time.zone.now)
      event_type = :import_from_dqt
      heading = "Early roll-out mentor imported from DQT"

      new(event_type:, author:, teacher:, heading:, body:, happened_at:).record_event!
    end

    def self.record_teacher_trs_deactivated_event!(author:, teacher:, happened_at: Time.zone.now)
      event_type = :teacher_trs_deactivated
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} was deactivated in TRS"
      body = "TRS API returned 410 so the record was marked as deactivated"

      new(event_type:, author:, teacher:, heading:, body:, happened_at:).record_event!
    end

    def self.record_teacher_trs_not_found_event!(author:, teacher:, happened_at: Time.zone.now)
      event_type = :teacher_trs_not_found
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} was not found in TRS"
      body = "TRS API returned 404 so the record was marked as not found"

      new(event_type:, author:, teacher:, heading:, body:, happened_at:).record_event!
    end

    def self.record_teacher_trs_merged_event!(author:, teacher:, body:, happened_at: Time.zone.now)
      event_type = :teacher_trs_merged
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} was merged into another TRS record"
      body = "TRS API returned 308 so the record was marked as merged. #{body}"

      new(event_type:, author:, teacher:, heading:, body:, happened_at:).record_event!
    end

    def self.record_teacher_trs_induction_start_date_updated_event!(author:, teacher:, appropriate_body_period:, induction_period:, happened_at: Time.zone.now)
      event_type = :teacher_trs_induction_start_date_updated
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name}’s induction start date was updated"

      new(event_type:, author:, appropriate_body_period:, teacher:, induction_period:, heading:, happened_at:).record_event!
    end

    def self.record_teacher_trs_induction_end_date_updated_event!(author:, teacher:, appropriate_body_period:, induction_period:, happened_at: Time.zone.now)
      event_type = :teacher_trs_induction_end_date_updated
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name}’s induction end date was updated"

      new(event_type:, author:, appropriate_body_period:, teacher:, induction_period:, heading:, happened_at:).record_event!
    end

    def self.record_teacher_ect_first_became_eligible_for_training_reset_event!(author:, teacher:, modifications:, happened_at: Time.zone.now)
      event_type = :teacher_ect_first_became_eligible_for_training_reset
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "ECT #{teacher_name}’s first became eligible for training timestamp was reset"

      new(event_type:, author:, teacher:, heading:, modifications:, happened_at:).record_event!
    end

    # Induction Extension Events

    def self.record_induction_extension_created_event!(author:, appropriate_body_period:, teacher:, induction_extension:, modifications:, happened_at: Time.zone.now)
      event_type = :induction_extension_created
      teacher_name = Teachers::Name.new(teacher).full_name
      actioner_suffix = appropriate_body_period ? " by #{appropriate_body_period.display_name}" : ""
      heading = "#{teacher_name}’s induction extended by #{induction_extension.number_of_terms} terms#{actioner_suffix}"

      new(event_type:, author:, appropriate_body_period:, teacher:, induction_extension:, modifications:, heading:, happened_at:).record_event!
    end

    def self.record_induction_extension_updated_event!(author:, appropriate_body_period:, teacher:, induction_extension:, modifications:, happened_at: Time.zone.now)
      event_type = :induction_extension_updated
      teacher_name = Teachers::Name.new(teacher).full_name
      actioner_suffix = appropriate_body_period ? " by #{appropriate_body_period.display_name}" : ""
      heading = "#{teacher_name}’s induction extended by #{induction_extension.number_of_terms} terms#{actioner_suffix}"

      new(event_type:, author:, appropriate_body_period:, teacher:, induction_extension:, modifications:, heading:, happened_at:).record_event!
    end

    def self.record_induction_extension_deleted_event!(author:, appropriate_body_period:, teacher:, number_of_terms:, happened_at: Time.zone.now)
      event_type = :induction_extension_deleted
      teacher_name = Teachers::Name.new(teacher).full_name
      actioner_suffix = appropriate_body_period ? " by #{appropriate_body_period.display_name}" : ""
      heading = "#{teacher_name}’s induction extension of #{number_of_terms} terms was deleted#{actioner_suffix}"

      new(event_type:, author:, appropriate_body_period:, teacher:, heading:, happened_at:).record_event!
    end

    def self.record_induction_period_reopened_event!(author:, induction_period:, modifications:, teacher:, appropriate_body_period:, body:, zendesk_ticket_id:)
      event_type = :induction_period_reopened
      happened_at = Time.zone.now
      heading = "Induction period reopened"

      new(event_type:, induction_period:, modifications:, author:, appropriate_body_period:, teacher:, heading:, happened_at:, body:, zendesk_ticket_id:).record_event!
    end

    # ECT and mentor events

    def self.record_teacher_registered_as_mentor_event!(author:, mentor_at_school_period:, teacher:, school:, training_period:, lead_provider:, happened_at: Time.zone.now)
      event_type = :teacher_registered_as_mentor
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} was registered as a mentor at #{school.name}"

      new(event_type:, author:, heading:, mentor_at_school_period:, teacher:, school:, training_period:, lead_provider:, happened_at:).record_event!
    end

    def self.record_teacher_registered_as_ect_event!(author:, ect_at_school_period:, teacher:, school:, training_period:, happened_at: Time.zone.now)
      event_type = :teacher_registered_as_ect
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} was registered as an ECT at #{school.name}"
      schedule = training_period.schedule

      new(event_type:, author:, heading:, ect_at_school_period:, teacher:, school:, training_period:, schedule:, happened_at:).record_event!
    end

    def self.record_teacher_left_school_as_ect!(author:, ect_at_school_period:, teacher:, school:, training_period:, happened_at:)
      event_type = :teacher_left_school_as_ect
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name} left #{school.name}"

      new(event_type:, author:, heading:, ect_at_school_period:, teacher:, school:, training_period:, happened_at:).record_event!
    end

    def self.record_teacher_ect_at_school_period_deleted!(author:, teacher:, school:, started_on:, happened_at: Time.zone.now)
      event_type = :teacher_ect_at_school_period_deleted
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name}'s ECT at school period which was due to start on #{started_on} at #{school.name} was deleted"

      new(event_type:, author:, heading:, teacher:, school:, happened_at:).record_event!
    end

    def self.record_teacher_mentor_at_school_period_deleted!(author:, teacher:, school:, started_on:, happened_at: Time.zone.now)
      event_type = :teacher_mentor_at_school_period_deleted
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name}'s Mentor at school period which was due to start on #{started_on} at #{school.name} was deleted"

      new(event_type:, author:, heading:, teacher:, school:, happened_at:).record_event!
    end

    def self.record_teacher_ect_at_school_period_moved_school!(author:, teacher:, ect_at_school_period:, old_school_name_and_urn:, new_school:, happened_at: Time.zone.now)
      event_type = :teacher_ect_at_school_period_moved_school
      teacher_name = Teachers::Name.new(teacher).full_name
      new_school_name_and_urn = Schools::Name.new(new_school).name_and_urn

      heading = "#{teacher_name}'s ECT at school period at #{old_school_name_and_urn} was moved to #{new_school_name_and_urn}"

      metadata = { old_school_name_and_urn: }

      new(event_type:, author:, heading:, teacher:, ect_at_school_period:, school: new_school, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_ect_at_school_periods_merged!(author:, teacher:, successor_period:, periods:, happened_at: Time.zone.now)
      event_type = :teacher_ect_at_school_periods_merged
      teacher_name = Teachers::Name.new(teacher).full_name
      school_name = Schools::Name.new(successor_period.school).name_and_urn

      formatted_periods = periods.collect do |period|
        { school: period.school.name,
          started_on: period.started_on,
          finished_on: period.finished_on,
          id: period.id,
          urn: period.school.urn }
      end

      time_period = if successor_period.unfinished?
                      "from #{successor_period.started_on}"
                    else
                      "between #{successor_period.started_on} and #{successor_period.finished_on}"
                    end

      heading = "#{teacher_name}'s ECT at school periods #{time_period} were merged into a single period at #{school_name}"

      metadata = { periods: formatted_periods }

      new(event_type:, author:, heading:, teacher:, ect_at_school_period: successor_period, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_mentor_at_school_period_moved_school!(author:, teacher:, mentor_at_school_period:, old_school_name_and_urn:, new_school:, happened_at: Time.zone.now)
      event_type = :teacher_mentor_at_school_period_moved_school
      teacher_name = Teachers::Name.new(teacher).full_name
      new_school_name_and_urn = Schools::Name.new(new_school).name_and_urn
      heading = "#{teacher_name}'s Mentor at school period at #{old_school_name_and_urn} was moved to #{new_school_name_and_urn}"

      metadata = { old_school_name_and_urn: }

      new(event_type:, author:, heading:, teacher:, mentor_at_school_period:, school: new_school, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_mentor_at_school_periods_merged!(author:, teacher:, successor_period:, periods:, happened_at: Time.zone.now)
      event_type = :teacher_mentor_at_school_periods_merged
      teacher_name = Teachers::Name.new(teacher).full_name
      school_name = Schools::Name.new(successor_period.school).name_and_urn

      formatted_periods = periods.collect do |period|
        { school: period.school.name,
          started_on: period.started_on,
          finished_on: period.finished_on,
          id: period.id,
          urn: period.school.urn }
      end

      time_period = if successor_period.unfinished?
                      "from #{successor_period.started_on}"
                    else
                      "between #{successor_period.started_on} and #{successor_period.finished_on}"
                    end

      heading = "#{teacher_name}'s mentor at school periods #{time_period} were merged into a single period at #{school_name}"

      metadata = { periods: formatted_periods }

      new(event_type:, author:, heading:, teacher:, mentor_at_school_period: successor_period, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_starts_training_period_event!(author:, training_period:, ect_at_school_period:, mentor_at_school_period:, teacher:, school:, happened_at:)
      if ect_at_school_period.present? && mentor_at_school_period.present?
        fail(ArgumentError, "either ect_at_school_period or mentor_at_school_period permitted, not both")
      end

      if ect_at_school_period.nil? && mentor_at_school_period.nil?
        fail(ArgumentError, "either ect_at_school_period or mentor_at_school_period is required")
      end

      event_type = :teacher_starts_training_period
      teacher_name = Teachers::Name.new(teacher).full_name
      training_type = (ect_at_school_period.present?) ? "ECT" : "mentor"
      heading = "#{teacher_name} started a new #{training_type} training period"

      new(event_type:, author:, heading:, training_period:, ect_at_school_period:, mentor_at_school_period:, school:, teacher:, happened_at:).record_event!
    end

    def self.record_teacher_finishes_training_period_event!(author:, training_period:, ect_at_school_period:, mentor_at_school_period:, teacher:, school:, happened_at:)
      if ect_at_school_period.present? && mentor_at_school_period.present?
        fail(ArgumentError, "either ect_at_school_period or mentor_at_school_period permitted, not both")
      end

      if ect_at_school_period.nil? && mentor_at_school_period.nil?
        fail(ArgumentError, "either ect_at_school_period or mentor_at_school_period is required")
      end

      event_type = :teacher_finishes_training_period
      teacher_name = Teachers::Name.new(teacher).full_name
      training_type = (ect_at_school_period.present?) ? "ECT" : "mentor"
      heading = "#{teacher_name} finished their #{training_type} training period"

      new(event_type:, author:, heading:, training_period:, ect_at_school_period:, mentor_at_school_period:, school:, teacher:, happened_at:).record_event!
    end

    def self.record_teacher_starts_mentoring_event!(author:, mentor:, mentee:, mentor_at_school_period:, mentorship_period:, school:, happened_at: Time.zone.now)
      event_type = :teacher_starts_mentoring
      mentor_name = Teachers::Name.new(mentor).full_name
      mentee_name = Teachers::Name.new(mentee).full_name
      heading = "#{mentor_name} started mentoring #{mentee_name}"
      metadata = { mentor_id: mentor.id, mentee_id: mentee.id }

      new(event_type:, author:, heading:, mentorship_period:, mentor_at_school_period:, teacher: mentor, school:, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_starts_being_mentored_event!(author:, mentor:, mentee:, ect_at_school_period:, mentorship_period:, school:, happened_at: Time.zone.now)
      event_type = :teacher_starts_being_mentored
      mentor_name = Teachers::Name.new(mentor).full_name
      mentee_name = Teachers::Name.new(mentee).full_name
      heading = "#{mentee_name} is being mentored by #{mentor_name}"
      metadata = { mentor_id: mentor.id, mentee_id: mentee.id }

      new(event_type:, author:, heading:, mentorship_period:, ect_at_school_period:, teacher: mentee, school:, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_finishes_mentoring_event!(author:, mentor:, mentee:, mentor_at_school_period:, mentorship_period:, school:, happened_at:)
      event_type = :teacher_finishes_mentoring
      mentor_name = Teachers::Name.new(mentor).full_name
      mentee_name = Teachers::Name.new(mentee).full_name
      heading = "#{mentor_name} finished mentoring #{mentee_name}"
      metadata = { mentor_id: mentor.id, mentee_id: mentee.id }

      new(event_type:, author:, heading:, mentorship_period:, mentor_at_school_period:, teacher: mentor, school:, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_mentorship_period_removed_event!(author:, mentor:, mentee:, mentor_at_school_period:, school:, old_ect_start_date:, new_ect_start_date:, happened_at: Time.zone.now)
      event_type = :teacher_mentorship_period_removed
      mentor_name = Teachers::Name.new(mentor).full_name
      mentee_name = Teachers::Name.new(mentee).full_name
      heading = "#{mentor_name} is no longer mentoring #{mentee_name} because #{mentee_name}'s school start date changed from #{old_ect_start_date.to_fs(:govuk)} to #{new_ect_start_date.to_fs(:govuk)}"
      metadata = {
        mentor_id: mentor.id,
        mentee_id: mentee.id,
        old_ect_start_date: old_ect_start_date.to_s,
        new_ect_start_date: new_ect_start_date.to_s
      }

      new(event_type:, author:, heading:, mentor_at_school_period:, teacher: mentor, school:, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_finishes_being_mentored_event!(author:, mentor:, mentee:, ect_at_school_period:, mentorship_period:, school:, happened_at:)
      event_type = :teacher_finishes_being_mentored
      mentor_name = Teachers::Name.new(mentor).full_name
      mentee_name = Teachers::Name.new(mentee).full_name
      heading = "#{mentee_name} is no longer being mentored by #{mentor_name}"
      metadata = { mentor_id: mentor.id, mentee_id: mentee.id }

      new(event_type:, author:, heading:, mentorship_period:, ect_at_school_period:, teacher: mentee, school:, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_email_updated_event!(old_email:, new_email:, author:, school:, teacher:, happened_at:, ect_at_school_period: nil, mentor_at_school_period: nil)
      event_type = :teacher_email_address_updated
      heading = TransitionDescription.for("email address", from: old_email, to: new_email)

      new(event_type:, author:, heading:, ect_at_school_period:, mentor_at_school_period:, school:, teacher:, happened_at:).record_event!
    end

    def self.record_teacher_working_pattern_updated_event!(old_working_pattern:, new_working_pattern:, author:, ect_at_school_period:, school:, teacher:, happened_at:)
      event_type = :teacher_working_pattern_updated
      heading = TransitionDescription.for(
        "working pattern",
        from: old_working_pattern.humanize.downcase,
        to: new_working_pattern.humanize.downcase
      )

      new(event_type:, author:, heading:, ect_at_school_period:, school:, teacher:, happened_at:).record_event!
    end

    def self.record_teacher_school_start_date_updated_event!(old_start_date:, new_start_date:, author:, ect_at_school_period:, school:, teacher:, happened_at:)
      event_type = :teacher_school_start_date_updated
      heading = TransitionDescription.for(
        "school start date",
        from: old_start_date.to_fs(:govuk),
        to: new_start_date.to_fs(:govuk)
      )

      new(
        event_type:,
        author:,
        heading:,
        ect_at_school_period:,
        school:,
        teacher:,
        happened_at:
      ).record_event!
    end

    def self.record_teacher_training_programme_updated_event!(old_training_programme:, new_training_programme:, author:, ect_at_school_period:, school:, teacher:, happened_at:)
      event_type = :teacher_training_programme_updated
      heading = TransitionDescription.for(
        "training programme",
        from: old_training_programme.humanize.downcase,
        to: new_training_programme.humanize.downcase
      )

      new(event_type:, author:, heading:, ect_at_school_period:, school:, teacher:, happened_at:).record_event!
    end

    # Records a change in lead provider for either an ECT or mentor, depending which period is given
    def self.record_teacher_training_lead_provider_updated_event!(old_lead_provider_name:, new_lead_provider_name:, author:, ect_at_school_period:, mentor_at_school_period:, school:, teacher:, happened_at:)
      event_type = :teacher_training_lead_provider_updated
      heading = TransitionDescription.for(
        "lead provider",
        from: old_lead_provider_name,
        to: new_lead_provider_name
      )

      new(event_type:, author:, heading:, ect_at_school_period:, mentor_at_school_period:, school:, teacher:, happened_at:).record_event!
    end

    def self.record_teacher_left_school_as_mentor!(author:, mentor_at_school_period:, teacher:, school:, happened_at:)
      event_type = :teacher_left_school_as_mentor
      teacher_name = Teachers::Name.new(teacher).full_name
      school_name = school.name
      heading = "#{teacher_name} left #{school_name}"

      new(event_type:, author:, heading:, mentor_at_school_period:, teacher:, school:, happened_at:).record_event!
    end

    def self.record_teacher_training_period_deferred_event!(author:, training_period:, teacher:, lead_provider:, modifications:, happened_at: Time.zone.now)
      event_type = :teacher_defers_training_period
      teacher_name = Teachers::Name.new(teacher).full_name
      training_type = (training_period.for_ect?) ? "ECT" : "mentor"
      heading = "#{teacher_name}’s #{training_type} training period was deferred by #{lead_provider.name}"

      new(event_type:, author:, heading:, training_period:, teacher:, lead_provider:, modifications:, happened_at:).record_event!
    end

    def self.record_teacher_training_period_withdrawn_event!(author:, training_period:, teacher:, lead_provider:, modifications:, happened_at: Time.zone.now)
      event_type = :teacher_withdraws_training_period
      teacher_name = Teachers::Name.new(teacher).full_name
      training_type = (training_period.for_ect?) ? "ECT" : "mentor"
      heading = "#{teacher_name}’s #{training_type} training period was withdrawn by #{lead_provider.name}"

      new(event_type:, author:, heading:, training_period:, teacher:, lead_provider:, modifications:, happened_at:).record_event!
    end

    def self.record_teacher_training_period_resumed_event!(author:, training_period:, teacher:, lead_provider:, metadata:, happened_at: Time.zone.now)
      event_type = :teacher_resumes_training_period
      teacher_name = Teachers::Name.new(teacher).full_name
      training_type = (training_period.for_ect?) ? "ECT" : "mentor"
      heading = "#{teacher_name}’s #{training_type} training period was resumed by #{lead_provider.name}"

      new(event_type:, author:, heading:, training_period:, teacher:, lead_provider:, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_schedule_changed_event!(author:, original_training_period:, original_schedule:, new_training_period:, teacher:, lead_provider:, happened_at: Time.zone.now)
      event_type = :teacher_changes_schedule_training_period
      teacher_name = Teachers::Name.new(teacher).full_name
      training_type = (original_training_period.for_ect?) ? "ECT" : "mentor"
      heading = "#{teacher_name}’s #{training_type} training changed schedule from #{original_schedule.description} to #{new_training_period.schedule.description} by #{lead_provider.name}"
      metadata = {
        training_period_id: new_training_period.id,
        from_schedule_id: original_schedule.id,
        to_schedule_id: new_training_period.schedule.id,
      }

      new(event_type:, author:, heading:, training_period: original_training_period, schedule: original_schedule, teacher:, lead_provider:, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_contract_period_changed_event!(
      author:,
      original_training_period:,
      new_training_period:,
      teacher:,
      from_contract_period:,
      to_contract_period:,
      happened_at: Time.zone.now
    )
      event_type = :teacher_training_period_contract_period_changed
      teacher_name = Teachers::Name.new(teacher).full_name
      training_type = (original_training_period.for_ect?) ? "ECT" : "mentor"
      heading = "#{teacher_name}’s #{training_type} training contract period changed from #{from_contract_period.year} to #{to_contract_period.year}"
      metadata = {
        new_training_period_id: new_training_period.id,
        to_contract_period_id: to_contract_period.id,
      }

      new(
        event_type:,
        author:,
        heading:,
        training_period: original_training_period,
        contract_period: from_contract_period,
        teacher:,
        metadata:,
        happened_at:
      ).record_event!
    end

    def self.record_teacher_training_periods_merged!(
      author:,
      teacher:,
      successor_period:,
      periods:,
      original_period_associations:,
      happened_at: Time.zone.now
    )
      event_type = :teacher_training_periods_merged
      teacher_name = Teachers::Name.new(teacher).full_name

      provider_name = if successor_period.school_led_training_programme?
                        nil
                      elsif successor_period.school_partnership.present?
                        "#{successor_period.lead_provider_name} & #{successor_period.delivery_partner_name}"
                      else
                        successor_period.expression_of_interest_lead_provider&.name
                      end

      training_period_description = if successor_period.school_led_training_programme?
                                      "school-led training periods"
                                    else
                                      "training periods with #{provider_name}"
                                    end

      formatted_periods = periods.collect do |period|
        original_associations = original_period_associations.fetch(period.id)

        {
          training_programme: period.training_programme,
          contract_period: period.schedule&.contract_period_year,
          schedule: period.schedule&.identifier,
          provider_name:,
          started_on: period.started_on,
          finished_on: period.finished_on,
          expression_of_interest_id: original_associations.fetch(:expression_of_interest_id),
          school_partnership_id: original_associations.fetch(:school_partnership_id),
          id: period.id,
        }
      end

      time_period = if successor_period.unfinished?
                      "from #{successor_period.started_on}"
                    else
                      "between #{successor_period.started_on} and #{successor_period.finished_on}"
                    end

      heading = "#{teacher_name}'s #{training_period_description} #{time_period} were merged into a single period"

      metadata = {
        periods: formatted_periods,
        retained_school_partnership_id: successor_period.school_partnership_id
      }

      new(
        event_type:,
        author:,
        heading:,
        teacher:,
        training_period: successor_period,
        metadata:,
        happened_at:
      ).record_event!
    end

    def self.record_teacher_mentorship_periods_merged!(author:, teacher:, successor_period:, periods:, happened_at: Time.zone.now)
      event_type = :teacher_mentorship_periods_merged
      teacher_name = Teachers::Name.new(teacher).full_name
      mentor_name = Teachers::Name.new(successor_period.mentor.teacher).full_name
      school_name = successor_period.mentor.school.name
      heading = "#{teacher_name}'s mentorship period at #{school_name} with #{mentor_name} merged into a single period"

      formatted_periods = periods.collect do |period|
        {
          started_on: period.started_on,
          finished_on: period.finished_on,
          id: period.id,
        }
      end

      metadata = { periods: formatted_periods }

      new(event_type:, author:, heading:, teacher:, mentorship_period: successor_period, metadata:, happened_at:).record_event!
    end

    def self.record_teacher_schedule_assigned_to_training_period!(author:, training_period:, teacher:, schedule:, happened_at: Time.zone.now)
      event_type = :teacher_schedule_assigned_to_training_period
      teacher_name = Teachers::Name.new(teacher).full_name
      training_type = (training_period.for_ect?) ? "ECT" : "mentor"
      heading = "#{teacher_name}’s #{training_type} training period schedule was set to #{schedule.description}"

      new(event_type:, author:, heading:, training_period:, teacher:, schedule:, happened_at:).record_event!
    end

    def self.record_training_period_assigned_to_school_partnership_event!(
      author:,
      training_period:,
      ect_at_school_period:,
      mentor_at_school_period:,
      school_partnership:,
      lead_provider:,
      delivery_partner:,
      school:,
      teacher:,
      happened_at: Time.zone.now
    )
      if ect_at_school_period.present? && mentor_at_school_period.present?
        fail(ArgumentError, "either ect_at_school_period or mentor_at_school_period permitted, not both")
      end

      if ect_at_school_period.nil? && mentor_at_school_period.nil?
        fail(ArgumentError, "either ect_at_school_period or mentor_at_school_period is required")
      end

      event_type = :training_period_assigned_to_school_partnership
      teacher_name = Teachers::Name.new(teacher).full_name
      training_type = ect_at_school_period.present? ? "ECT" : "mentor"
      heading = "#{teacher_name}’s #{training_type} training period was assigned to a school partnership"

      new(
        event_type:,
        author:,
        heading:,
        training_period:,
        ect_at_school_period:,
        mentor_at_school_period:,
        school_partnership:,
        lead_provider:,
        delivery_partner:,
        school:,
        teacher:,
        happened_at:
      ).record_event!
    end

    def self.record_teacher_set_funding_eligibility_event!(author:, teacher:, teacher_type:, happened_at:, modifications:)
      event_type = :teacher_funding_eligibility_set
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name}'s #{teacher_type} funding eligibility was set"

      new(event_type:, author:, heading:, teacher:, happened_at:, modifications:).record_event!
    end

    def self.record_mentor_completion_status_change!(author:, teacher:, training_period:, declaration:, modifications:, happened_at: Time.zone.now)
      event_type = :mentor_completion_status_change
      teacher_name = Teachers::Name.new(teacher).full_name
      status = teacher.mentor_became_ineligible_for_funding_on ? "completed" : "not completed"
      heading = "#{teacher_name}’s mentor completion status changed to #{status}"

      new(event_type:, author:, heading:, teacher:, training_period:, declaration:, modifications:, happened_at:).record_event!
    end

    def self.record_teacher_declaration_voided!(author:, teacher:, training_period:, declaration:, happened_at: Time.current)
      event_type = :teacher_declaration_voided
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name}’s declaration was voided"

      new(event_type:, author:, heading:, teacher:, training_period:, declaration:, happened_at:).record_event!
    end

    def self.record_teacher_declaration_awaiting_clawback!(author:, teacher:, training_period:, declaration:, happened_at: Time.current)
      event_type = :teacher_declaration_awaiting_clawback
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name}’s declaration was marked as awaiting clawback"

      new(event_type:, author:, heading:, teacher:, training_period:, declaration:, happened_at:).record_event!
    end

    def self.record_teacher_declaration_eligible!(author:, teacher:, training_period:, declaration:, happened_at: Time.current)
      event_type = :teacher_declaration_eligible
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "#{teacher_name}’s #{declaration.declaration_type} declaration was marked as eligible"

      new(event_type:, author:, heading:, teacher:, training_period:, declaration:, happened_at:).record_event!
    end

    # Bulk Upload Events

    def self.record_bulk_upload_started_event!(author:, batch:)
      event_type = :bulk_upload_started
      heading = "#{batch.appropriate_body_period.display_name} started a bulk #{batch.batch_type}"

      new(event_type:, author:, appropriate_body_period: batch.appropriate_body_period, pending_induction_submission_batch: batch, heading:, happened_at: Time.zone.now).record_event!
    end

    def self.record_bulk_upload_completed_event!(author:, batch:)
      event_type = :bulk_upload_completed
      heading = "#{batch.appropriate_body_period.display_name} completed a bulk #{batch.batch_type}"

      new(event_type:, author:, appropriate_body_period: batch.appropriate_body_period, pending_induction_submission_batch: batch, heading:, happened_at: Time.zone.now).record_event!
    end

    # API Token Events

    def self.record_lead_provider_api_token_created_event!(author:, api_token:)
      event_type = :lead_provider_api_token_created
      lead_provider = api_token.lead_provider
      heading = "An API token was created for lead provider: #{lead_provider.name}"
      metadata = { description: api_token.description }

      new(event_type:, author:, heading:, lead_provider:, happened_at: Time.zone.now, metadata:).record_event!
    end

    def self.record_lead_provider_api_token_revoked_event!(author:, api_token:)
      event_type = :lead_provider_api_token_revoked
      lead_provider = api_token.lead_provider
      heading = "An API token was revoked for lead provider: #{lead_provider.name}"
      metadata = { description: api_token.description }

      new(event_type:, author:, heading:, lead_provider:, happened_at: Time.zone.now, metadata:).record_event!
    end

    # OAuth Events

    def self.record_oauth_authorization_created_event!(author:, authorization:)
      event_type = :oauth_authorization_created
      client = authorization.client
      appropriate_body_period = authorization.appropriate_body_period
      heading = "#{client.name} was authorised by #{appropriate_body_period.display_name}"
      metadata = { client_name: client.name, client_id: client.client_id }
      oauth_client = authorization.client

      new(event_type:,
          author:,
          heading:,
          appropriate_body_period:,
          happened_at: Time.zone.now,
          oauth_client:,
          metadata:).record_event!
    end

    def self.record_api_oauth_authorization_code_exchanged_event!(author:, authorization:)
      event_type = :api_oauth_authorization_code_exchanged
      heading = "Authorization code exchanged by client '#{authorization.client.name}' for '#{authorization.appropriate_body_period.display_name}'"
      appropriate_body_period = authorization.appropriate_body_period
      happened_at = authorization.code_exchanged_at
      oauth_client = authorization.client

      new(
        event_type:,
        author:,
        heading:,
        appropriate_body_period:,
        happened_at:,
        oauth_client:
      ).record_event!
    end

    def self.record_api_oauth_access_token_revoked_event!(author:, authorization:)
      event_type = :api_oauth_access_token_revoked
      heading = "Access token revoked by client '#{authorization.client.name}' for '#{authorization.appropriate_body_period.display_name}'"
      appropriate_body_period = authorization.appropriate_body_period
      happened_at = authorization.revoked_at
      oauth_client = authorization.client

      new(
        event_type:,
        author:,
        heading:,
        appropriate_body_period:,
        happened_at:,
        oauth_client:
      ).record_event!
    end

    # API Client Events

    def self.record_api_client_created_event!(author:, client:, modifications:, happened_at: Time.zone.now)
      event_type = :api_client_created
      heading = "API client '#{client.name}' added"

      new(event_type:, author:, heading:, oauth_client: client, modifications:, happened_at:).record_event!
    end

    def self.record_api_client_updated_event!(author:, client:, modifications:, happened_at: Time.zone.now)
      event_type = :api_client_updated
      heading = "API client '#{client.name}' updated"

      new(event_type:, author:, heading:, oauth_client: client, modifications:, happened_at:).record_event!
    end

    def self.record_api_client_secret_rotated_event!(author:, client:, happened_at: Time.zone.now)
      event_type = :api_client_secret_rotated
      heading = "API client '#{client.name}' secret rotated"

      new(event_type:, author:, heading:, oauth_client: client, happened_at:).record_event!
    end

    # School Partnership Events

    def self.record_school_partnership_created_event!(author:, school_partnership:)
      event_type = :school_partnership_created
      school = school_partnership.school
      delivery_partner = school_partnership.delivery_partner
      lead_provider = school_partnership.lead_provider
      contract_period = school_partnership.contract_period
      heading = "#{school.name} partnered with #{delivery_partner.name} (via #{lead_provider.name}) for #{contract_period.year}"
      metadata = {
        contract_period_year: contract_period.year,
      }

      new(
        event_type:,
        author:,
        heading:,
        school_partnership:,
        delivery_partner:,
        school:,
        lead_provider:,
        happened_at: Time.zone.now,
        metadata:
      ).record_event!
    end

    def self.record_school_partnership_reused_event!(
      author:,
      school_partnership:,
      previous_school_partnership_id:,
      happened_at: Time.zone.now
    )
      fail(NotPersistedRecord, "school_partnership") unless school_partnership&.persisted?

      event_type = :school_partnership_reused
      school           = school_partnership.school
      delivery_partner = school_partnership.delivery_partner
      lead_provider    = school_partnership.lead_provider
      contract_period  = school_partnership.contract_period

      heading = "#{school.name} reused a previous partnership "\
                "with #{delivery_partner.name} (via #{lead_provider.name}) "\
                "for #{contract_period.year}"

      metadata = {
        previous_school_partnership_id:,
        reused_into_contract_period_year: contract_period.year
      }

      new(
        event_type:,
        author:,
        heading:,
        school_partnership:,
        delivery_partner:,
        school:,
        lead_provider:,
        happened_at:,
        metadata:
      ).record_event!
    end

    def self.record_school_partnership_recreated_event!(author:, old_school_partnership:, new_school_partnership:, happened_at: Time.zone.now)
      event_type = :school_partnership_recreated

      old_school = old_school_partnership.school
      school = new_school_partnership.school
      school_partnership = new_school_partnership
      delivery_partner = new_school_partnership.delivery_partner
      lead_provider = new_school_partnership.lead_provider
      contract_period = new_school_partnership.contract_period

      heading = "School partnership with #{lead_provider.name} and #{delivery_partner.name} in #{contract_period.year} at #{old_school.name} was recreated at #{school.name}."

      metadata = {
        old_school_partnership:,
        old_school:
      }

      new(
        event_type:,
        author:,
        heading:,
        school_partnership:,
        delivery_partner:,
        school:,
        lead_provider:,
        happened_at:,
        metadata:
      ).record_event!
    end

    def self.record_school_partnership_updated_event!(author:, school_partnership:, previous_delivery_partner:, modifications:)
      event_type = :school_partnership_updated
      school = school_partnership.school
      delivery_partner = school_partnership.delivery_partner
      lead_provider = school_partnership.lead_provider
      contract_period = school_partnership.contract_period
      heading = "#{school.name} changed partnership from #{previous_delivery_partner.name} to #{delivery_partner.name} (via #{lead_provider.name}) for #{contract_period.year}"
      metadata = {
        contract_period_year: contract_period.year,
      }

      new(
        event_type:,
        author:,
        heading:,
        school_partnership:,
        delivery_partner:,
        school:,
        lead_provider:,
        happened_at: Time.zone.now,
        metadata:,
        modifications:
      ).record_event!
    end

    def self.record_school_eligibility_changed_event!(author:, school:, school_name:, eligibility:, modifications:, happened_at: Time.zone.now)
      event_type = :school_eligibility_changed
      status = eligibility ? "eligible" : "ineligible"
      heading = "#{school_name} became #{status}"

      new(
        event_type:,
        author:,
        heading:,
        school:,
        happened_at:,
        modifications:
      ).record_event!
    end

    def self.record_school_induction_tutor_confirmed_event!(author:, school:, name:, email:, contract_period_year:)
      event_type = :school_induction_tutor_confirmed
      heading = "Induction Tutor #{name} confirmed for #{contract_period_year}"

      metadata = { contract_period_year:, name:, email: }

      new(
        event_type:,
        author:,
        heading:,
        school:,
        happened_at: Time.zone.now,
        metadata:
      ).record_event!
    end

    def self.record_school_induction_tutor_updated_event!(author:, school:, old_name:, new_name:, new_email:, contract_period_year:)
      event_type = :school_induction_tutor_updated
      heading = TransitionDescription.for("Induction Tutor for #{contract_period_year}", from: old_name, to: new_name)

      metadata = { contract_period_year:, name: new_name, email: new_email }

      new(
        event_type:,
        author:,
        heading:,
        school:,
        happened_at: Time.zone.now,
        metadata:
      ).record_event!
    end

    # School User Sign-in Events

    def self.record_school_user_signs_in_event!(author:, school:, happened_at: Time.zone.now)
      event_type = :school_user_signs_in
      heading = "#{author.name} has signed into #{school.name}"

      new(event_type:, author:, heading:, school:, happened_at:).record_event!
    end

    # Statement Events

    def self.record_statement_authorised_for_payment_event!(author:, statement:, happened_at: Time.zone.now)
      event_type = :statement_authorised_for_payment

      framework_agreement = statement.framework_agreement
      lead_provider        = framework_agreement.lead_provider
      heading              = "Statement authorised for payment"

      metadata = {
        contract_period_year: framework_agreement.contract_period_year
      }

      new(
        event_type:,
        author:,
        heading:,
        statement:,
        framework_agreement:,
        lead_provider:,
        happened_at:,
        metadata:
      ).record_event!
    end

    def self.record_statement_marked_payable!(author:, statement:, happened_at: Time.current)
      event_type = :statement_marked_payable

      framework_agreement = statement.framework_agreement
      lead_provider        = framework_agreement.lead_provider
      heading              = "Statement marked as payable"

      metadata = {
        contract_period_year: framework_agreement.contract_period_year
      }

      new(
        event_type:,
        author:,
        heading:,
        statement:,
        framework_agreement:,
        lead_provider:,
        happened_at:,
        metadata:
      ).record_event!
    end

    # Statement Adjustment Events

    def self.record_statement_adjustment_added_event!(author:, statement_adjustment:)
      event_type = :statement_adjustment_added
      heading = "Statement adjustment added: #{statement_adjustment.payment_type}"
      metadata = {
        payment_type: statement_adjustment.payment_type,
        amount: statement_adjustment.amount,
      }

      statement = statement_adjustment.statement
      framework_agreement = statement.framework_agreement
      lead_provider = framework_agreement.lead_provider

      new(
        event_type:,
        author:,
        heading:,
        statement:,
        statement_adjustment:,
        framework_agreement:,
        lead_provider:,
        happened_at: Time.zone.now,
        metadata:
      ).record_event!
    end

    def self.record_statement_adjustment_updated_event!(author:, statement_adjustment:)
      event_type = :statement_adjustment_updated
      heading = "Statement adjustment updated: #{statement_adjustment.payment_type}"
      metadata = {
        payment_type: statement_adjustment.payment_type,
        amount: statement_adjustment.amount,
      }

      statement = statement_adjustment.statement
      framework_agreement = statement.framework_agreement
      lead_provider = framework_agreement.lead_provider

      new(
        event_type:,
        author:,
        heading:,
        statement:,
        statement_adjustment:,
        framework_agreement:,
        lead_provider:,
        happened_at: Time.zone.now,
        metadata:
      ).record_event!
    end

    def self.record_statement_adjustment_deleted_event!(author:, statement_adjustment:)
      event_type = :statement_adjustment_deleted
      heading = "Statement adjustment deleted: #{statement_adjustment.payment_type}"
      metadata = {
        payment_type: statement_adjustment.payment_type,
        amount: statement_adjustment.amount,
      }

      statement = statement_adjustment.statement
      framework_agreement = statement.framework_agreement
      lead_provider = framework_agreement.lead_provider

      new(
        event_type:,
        author:,
        heading:,
        statement:,
        framework_agreement:,
        lead_provider:,
        happened_at: Time.zone.now,
        metadata:
      ).record_event!
    end

    # Lead Provider Delivery Partnership Events

    def self.record_lead_provider_delivery_partnership_added_event!(author:, delivery_partner:, lead_provider:, contract_period:, lead_provider_delivery_partnership:)
      event_type = :lead_provider_delivery_partnership_added
      heading = "#{lead_provider.name} partnered with #{delivery_partner.name} for #{contract_period.year}"

      new(
        event_type:,
        author:,
        heading:,
        delivery_partner:,
        lead_provider:,
        lead_provider_delivery_partnership:,
        happened_at: Time.zone.now
      ).record_event!
    end

    def self.record_lead_provider_delivery_partnership_removed_event!(author:, delivery_partner:, lead_provider:, contract_period:)
      event_type = :lead_provider_delivery_partnership_removed
      heading = "#{lead_provider.name} partnership with #{delivery_partner.name} for #{contract_period.year} removed"

      new(
        event_type:,
        author:,
        heading:,
        delivery_partner:,
        lead_provider:,
        happened_at: Time.zone.now
      ).record_event!
    end

    # Framework Agreement Events

    def self.record_framework_agreement_created_event!(author:, framework_agreement:, happened_at: Time.zone.now)
      event_type = :framework_agreement_created
      lead_provider = framework_agreement.lead_provider
      contract_period = framework_agreement.contract_period
      heading = "#{lead_provider.name} added for #{contract_period.year}"

      new(event_type:, author:, heading:, framework_agreement:, lead_provider:, happened_at:).record_event!
    end

    # The framework agreement is destroyed before this fires, so we record the
    # surviving lead provider rather than a relationship to the deleted record.
    def self.record_framework_agreement_deleted_event!(author:, lead_provider:, contract_period:, happened_at: Time.zone.now)
      event_type = :framework_agreement_deleted
      heading = "#{lead_provider.name} removed for #{contract_period.year}"

      new(event_type:, author:, heading:, lead_provider:, happened_at:).record_event!
    end

    # Contract Events

    def self.record_contract_created_event!(author:, contract:, happened_at: Time.zone.now)
      event_type = :contract_created
      framework_agreement = contract.framework_agreement
      lead_provider = framework_agreement.lead_provider
      heading = "Contract created: #{contract.description} for #{lead_provider.name}"

      new(event_type:, author:, heading:, framework_agreement:, lead_provider:, happened_at:).record_event!
    end

    def self.record_contract_updated_event!(author:, contract:, modifications:, happened_at: Time.zone.now)
      event_type = :contract_updated
      framework_agreement = contract.framework_agreement
      lead_provider = framework_agreement.lead_provider
      heading = "Contract updated: #{contract.description} for #{lead_provider.name}"

      new(event_type:, author:, heading:, framework_agreement:, lead_provider:, happened_at:, modifications:).record_event!
    end

    def self.record_contract_deleted_event!(author:, contract:, framework_agreement:, happened_at: Time.zone.now)
      event_type = :contract_deleted
      lead_provider = framework_agreement.lead_provider
      heading = "Contract deleted: #{contract.description} for #{lead_provider.name}"

      new(event_type:, author:, heading:, framework_agreement:, lead_provider:, happened_at:).record_event!
    end

    # Delivery Partner Events

    def self.record_delivery_partner_created_event!(author:, delivery_partner:, happened_at: Time.zone.now)
      event_type = :delivery_partner_created
      heading    = "Delivery partner #{delivery_partner.name} created"

      new(
        event_type:,
        author:,
        delivery_partner:,
        heading:,
        happened_at:
      ).record_event!
    end

    def self.record_delivery_partner_name_changed_event!(author:, delivery_partner:, from:, to:, happened_at: Time.zone.now)
      event_type    = :delivery_partner_name_changed
      heading       = "Delivery partner name changed"
      modifications = { "name" => [from, to] }

      new(
        event_type:,
        author:,
        delivery_partner:,
        heading:,
        happened_at:,
        modifications:
      ).record_event!
    end

    # Admin events

    def self.record_dfe_user_created_event!(author:, user:, modifications:, happened_at: Time.zone.now)
      event_type = :dfe_user_created
      heading = "User #{user.name} added"

      new(event_type:, author:, user:, heading:, modifications:, happened_at:).record_event!
    end

    def self.record_dfe_user_updated_event!(author:, user:, modifications:, happened_at: Time.zone.now)
      event_type = :dfe_user_updated
      heading = "User #{user.name} updated"

      new(event_type:, author:, user:, heading:, modifications:, happened_at:).record_event!
    end

    def self.record_dfe_user_deleted_event!(author:, user_name:, user_email:, user_role:, happened_at: Time.zone.now)
      event_type = :dfe_user_deleted
      heading = "User #{user_name} removed"
      metadata = {
        name: user_name,
        email: user_email,
        role: user_role,
      }
      new(event_type:, author:, heading:, metadata:, happened_at:).record_event!
    end

    def self.record_otp_account_locked_event!(user:, modifications:, author: Events::SystemAuthor.new, happened_at: Time.zone.now)
      event_type = :otp_account_locked
      heading = "#{user.name}’s account was locked after too many failed OTP attempts"

      new(event_type:, author:, user:, heading:, modifications:, happened_at:).record_event!
    end

    def self.record_otp_account_unlocked_event!(author:, user:, modifications:, happened_at: Time.zone.now)
      event_type = :otp_account_unlocked
      heading = "#{user.name}’s account was unlocked"

      new(event_type:, author:, user:, heading:, modifications:, happened_at:).record_event!
    end

    def self.record_admin_data_fix_event!(author:, body:, zendesk_ticket_id:, modifications:, metadata:, record:, happened_at: Time.zone.now)
      event_type = :admin_data_fix
      heading = "Admin data fix: #{metadata[:gid]} (#{metadata[:action]})"
      new(
        event_type:,
        author:,
        heading:,
        body:,
        zendesk_ticket_id:,
        modifications:,
        metadata:,
        happened_at:,
        **relationship_for(record)
      ).record_event!
    end

    # Declarations events

    def self.record_declaration_created_event!(author:, teacher:, lead_provider:, declaration:)
      event_type = :teacher_declaration_created
      teacher_name = Teachers::Name.new(teacher).full_name
      heading = "A new declaration (#{declaration.declaration_type} - #{declaration.payment_status}) with id #{declaration.id} was created for the teacher: #{teacher_name} (#{lead_provider.name})"

      new(
        event_type:,
        author:,
        heading:,
        teacher:,
        declaration:,
        lead_provider:,
        happened_at: Time.zone.now
      ).record_event!
    end

    def self.record_teacher_declaration_payable!(author:, teacher:, training_period:, declaration:, happened_at: Time.current)
      event_type = :teacher_declaration_payable
      teacher_name = Teachers::Name.new(teacher).full_name
      declaration_type = declaration.declaration_type
      heading = "#{teacher_name}'s #{declaration_type} declaration was marked as payable"

      new(event_type:, author:, heading:, teacher:, training_period:, declaration:, happened_at:).record_event!
    end

    def self.record_teacher_declaration_paid!(author:, teacher:, training_period:, declaration:, happened_at: Time.current)
      event_type = :teacher_declaration_paid
      teacher_name = Teachers::Name.new(teacher).full_name
      declaration_type = declaration.declaration_type
      heading = "#{teacher_name}'s #{declaration_type} declaration was paid"

      new(event_type:, author:, heading:, teacher:, training_period:, declaration:, happened_at:).record_event!
    end

    def self.record_teacher_declaration_clawed_back!(author:, teacher:, training_period:, declaration:, happened_at: Time.current)
      event_type = :teacher_declaration_clawed_back
      teacher_name = Teachers::Name.new(teacher).full_name
      declaration_type = declaration.declaration_type
      heading = "#{teacher_name}'s #{declaration_type} declaration was clawed back"

      new(event_type:, author:, heading:, teacher:, training_period:, declaration:, happened_at:).record_event!
    end

    def self.record_teacher_appropriate_body_changed!(author:, ect_at_school_period:, old_appropriate_body_period:, new_appropriate_body_period:, happened_at: Time.current)
      event_type = :teacher_appropriate_body_changed
      teacher = ect_at_school_period.teacher
      old_appropriate_body_name = old_appropriate_body_period&.display_name || "Not reported"
      heading = TransitionDescription.for("appropriate body", from: old_appropriate_body_name, to: new_appropriate_body_period.display_name)

      new(event_type:, author:, heading:, teacher:, ect_at_school_period:, appropriate_body_period: new_appropriate_body_period, happened_at:).record_event!
    end

    # Contract periods Events

    def self.record_contract_period_added_event!(author:, contract_period:)
      event_type = :contract_period_added
      heading = "Contract period added: #{contract_period.year}"
      metadata = {
        year: contract_period.year,
        started_on: contract_period.started_on,
        finished_on: contract_period.finished_on,
        detailed_evidence_types_enabled: contract_period.detailed_evidence_types_enabled,
        mentor_funding_enabled: contract_period.mentor_funding_enabled,
        uplift_fees_enabled: contract_period.uplift_fees_enabled,
        declarations_in_sequence_enabled: contract_period.declarations_in_sequence_enabled
      }

      new(event_type:, author:, heading:, contract_period:, happened_at: Time.zone.now, metadata:).record_event!
    end

    def self.record_contract_period_updated_event!(author:, contract_period:, modifications:)
      event_type = :contract_period_updated
      heading = "Contract period updated: #{contract_period.year}"

      new(event_type:, author:, heading:, contract_period:, happened_at: Time.zone.now, modifications:).record_event!
    end

    def self.record_schedule_added_event!(author:, schedule:)
      event_type = :schedule_added
      contract_period = schedule.contract_period
      heading = "#{schedule.description} added"

      new(event_type:, author:, heading:, contract_period:, happened_at: Time.zone.now).record_event!
    end

    def self.record_schedule_deleted_event!(author:, schedule:)
      event_type = :schedule_deleted
      contract_period = schedule.contract_period
      heading = "#{schedule.description} removed"

      new(event_type:, author:, heading:, contract_period:, happened_at: Time.zone.now).record_event!
    end

    def self.record_milestone_added_event!(author:, milestone:)
      event_type = :milestone_added
      contract_period = milestone.schedule.contract_period
      heading = "Milestone #{milestone.declaration_type.titleize} added to #{milestone.schedule.description}"

      new(event_type:, author:, heading:, contract_period:, happened_at: Time.zone.now).record_event!
    end

    def self.record_milestone_deleted_event!(author:, milestone:)
      event_type = :milestone_deleted
      contract_period = milestone.schedule.contract_period
      heading = "Milestone #{milestone.declaration_type.titleize} removed from #{milestone.schedule.description}"

      new(event_type:, author:, heading:, contract_period:, happened_at: Time.zone.now).record_event!
    end

    # Statement Events

    def self.record_statement_created_event!(author:, statement:)
      event_type = :statement_created

      framework_agreement = statement.framework_agreement
      lead_provider        = framework_agreement.lead_provider
      heading              = "Statement created: #{Statements::Period.for(statement)} #{statement.fee_type} for #{lead_provider.name}"

      new(
        event_type:,
        author:,
        heading:,
        statement:,
        framework_agreement:,
        lead_provider:,
        happened_at: Time.zone.now
      ).record_event!
    end

    def self.record_statement_updated_event!(author:, statement:, modifications:)
      event_type = :statement_updated

      framework_agreement = statement.framework_agreement
      lead_provider        = framework_agreement.lead_provider
      heading              = "Statement updated: #{Statements::Period.for(statement)} #{statement.fee_type} for #{lead_provider.name}"

      new(
        event_type:,
        author:,
        heading:,
        statement:,
        framework_agreement:,
        lead_provider:,
        happened_at: Time.zone.now,
        modifications:
      ).record_event!
    end

    def self.record_statement_deleted_event!(author:, framework_agreement:, modifications:, heading:)
      event_type = :statement_deleted
      lead_provider = framework_agreement.lead_provider

      new(
        event_type:,
        author:,
        heading:,
        framework_agreement:,
        lead_provider:,
        happened_at: Time.zone.now,
        modifications:
      ).record_event!
    end

    # School Events

    def self.record_school_opened_event!(author:, school:, gias_school:, happened_at: Time.zone.now)
      event_type = :school_opened
      school_name = Schools::Name.new(school).name_and_urn

      heading = "#{school_name} opened"
      metadata = {
        gias_school_urn: gias_school.urn,
        gias_school_name: gias_school.name,
      }

      new(event_type:, author:, heading:, school:, happened_at:, metadata:).record_event!
    end

    def self.record_school_closed_event!(author:, school:, gias_school:, happened_at: Time.zone.now)
      event_type = :school_closed
      school_name = Schools::Name.new(school).name_and_urn

      heading = "#{school_name} closed"
      metadata = {
        gias_school_urn: gias_school.urn,
        gias_school_name: gias_school.name,
      }

      new(event_type:, author:, heading:, school:, happened_at:, metadata:).record_event!
    end

    def self.record_school_changed_event!(author:, school:, old_gias_school:, new_gias_school:, happened_at: Time.zone.now)
      event_type = :school_changed

      heading = "#{school.name} changed in GIAS (#{new_gias_school.urn} changed from #{old_gias_school.urn})"
      metadata = {
        old_gias_school_urn: old_gias_school.urn,
        old_gias_school_name: old_gias_school.name,
        new_gias_school_urn: new_gias_school.urn,
        new_gias_school_name: new_gias_school.name,
      }

      new(event_type:, author:, heading:, school:, happened_at:, metadata:).record_event!
    end

    def self.record_school_merged_event!(author:, school:, predecessor_gias_school:, successor_gias_school:, happened_at: Time.zone.now)
      event_type = :school_merged

      predecessor_gias_school_name = Schools::Name.new(predecessor_gias_school.school).name_and_urn
      successor_gias_school_name = Schools::Name.new(successor_gias_school.school).name_and_urn

      heading = "#{predecessor_gias_school_name} was merged into #{successor_gias_school_name} in GIAS"
      metadata = {
        predecessor_gias_school_urn: predecessor_gias_school.urn,
        predecessor_gias_school_name: predecessor_gias_school.name,
        successor_gias_school_urn: successor_gias_school.urn,
        successor_gias_school_name: successor_gias_school.name,
      }

      new(event_type:, author:, heading:, school:, happened_at:, metadata:).record_event!
    end

    ## band events

    def self.record_framework_agreement_band_added_event!(author:, band:)
      event_type = :band_added
      framework_agreement = band.framework_agreement
      lead_provider = framework_agreement.lead_provider
      contract_period = framework_agreement.contract_period
      heading = "Band #{band.letter} added to #{lead_provider.name} for #{contract_period.year}"

      new(
        event_type:,
        author:,
        heading:,
        framework_agreement:,
        lead_provider:,
        contract_period:,
        happened_at: Time.zone.now
      ).record_event!
    end

    def self.record_framework_agreement_band_updated_event!(author:, band:, modifications:)
      event_type = :band_updated
      framework_agreement = band.framework_agreement
      lead_provider = framework_agreement.lead_provider
      contract_period = framework_agreement.contract_period
      heading = "Band #{band.letter} updated for #{lead_provider.name} for #{contract_period.year}"

      new(
        event_type:,
        author:,
        heading:,
        framework_agreement:,
        lead_provider:,
        contract_period:,
        happened_at: Time.zone.now,
        modifications:
      ).record_event!
    end

    def self.record_framework_agreement_band_deleted_event!(author:, framework_agreement:, band_letter:)
      event_type = :band_deleted
      contract_period = framework_agreement.contract_period
      lead_provider = framework_agreement.lead_provider
      heading = "Band #{band_letter} deleted for #{lead_provider.name} for #{contract_period.year}"

      new(
        event_type:,
        author:,
        heading:,
        framework_agreement:,
        lead_provider:,
        contract_period:,
        happened_at: Time.zone.now
      ).record_event!
    end

    def self.record_api_mentorship_created_event!(**) = build_api_mentorship_created_event(**).record_event!

    def self.build_api_mentorship_created_event(framework_agreement:, mentorship_period:, in_reaction_to:, payload:)
      event_type = :api_mentorship_created
      lead_provider = framework_agreement.lead_provider
      heading = "Mentorship created for #{lead_provider.name}"
      metadata = { in_reaction_to_event_id: in_reaction_to&.id, payload: }

      new(event_type:, author: Events::SystemAuthor.new, heading:, lead_provider:, framework_agreement:, mentorship_period:, metadata:, happened_at: Time.zone.now)
    end

    def self.build_api_mentorship_updated_event(framework_agreement:, mentorship_period:, in_reaction_to:, payload:)
      event_type = :api_mentorship_updated
      lead_provider = framework_agreement.lead_provider
      heading = "Mentorship updated for #{lead_provider.name}"
      metadata = { in_reaction_to_event_id: in_reaction_to&.id, payload: }

      new(event_type:, author: Events::SystemAuthor.new, heading:, lead_provider:, framework_agreement:, mentorship_period:, metadata:, happened_at: Time.zone.now)
    end

    def self.build_api_mentorship_deleted_event(framework_agreement:, mentorship_period:, in_reaction_to:)
      event_type = :api_mentorship_deleted
      lead_provider = framework_agreement.lead_provider
      heading = "Mentorship deleted for #{lead_provider.name}"
      metadata = { in_reaction_to_event_id: in_reaction_to&.id }

      new(event_type:, author: Events::SystemAuthor.new, heading:, lead_provider:, framework_agreement:, mentorship_period:, metadata:, happened_at: Time.zone.now)
    end

    def self.relationship_for(record)
      relationships = {}
      belongs_to_name = record.model_name.singular.to_sym
      if record.persisted? && RELATIONSHIPS.include?(belongs_to_name)
        relationships[belongs_to_name] = record
      end
      relationships[:teacher] ||= record.teacher if record.respond_to?(:teacher)
      relationships.compact
    end
    private_class_method :relationship_for

  private

    def attributes
      { **event_attributes, **author_attributes, **relationship_attributes, **changelog_attributes }
    end

    def event_attributes
      {
        event_type:,
        heading:,
        body:,
        happened_at:,
        zendesk_ticket_id:,
      }.compact
    end

    # TODO: refactor to always use event_author_params
    def author_attributes
      case author
      when Sessions::User
        author.event_author_params
      when Events::SystemAuthor
        author.system_author_params
      when Events::LeadProviderAPIAuthor
        author.lead_provider_api_author_params
      when Events::AppropriateBodyBatchAuthor
        author.event_author_params
      when Events::AppropriateBodyAPIAuthor
        author.event_author_params
      else
        fail(InvalidAuthor, author.class)
      end
    end

    def relationship_attributes
      RELATIONSHIPS.index_with { public_send(it) }.compact
    end

    def changelog_attributes
      { modifications:, metadata: }.compact
    end

    def check_relationship_attributes_are_persisted
      relationship_attributes.each { |name, object| fail(NotPersistedRecord, name) if object && !object.persisted? }
    end
  end
end
