class RemoveInductionSeedData
  # remove teachers from the reserved TRN prefix ranges for ECT Manager (90), Mosaic (91) and DfE (99)
  def self.remove_teachers(search: "trn SIMILAR TO '9(0|1|9)_____'")
    raise "Cannot clear seed data in production!" if Rails.env.production?

    Teacher.transaction do
      Teacher.where(search).find_each do |teacher|
        # Billable declarations usually prevent the removal of a teacher, so destroy them first.
        Declaration.where(training_period_id: teacher.training_periods.select(:id)).find_each(&:destroy!)

        # The through association on Teacher is read-only because its source is a has_many.
        # Clear the references directly on each MentorAtSchoolPeriod to preserve the mentees' metadata.
        teacher.mentor_at_school_periods.find_each do |period|
          Metadata::TeacherLeadProvider.bypass_update_restrictions do
            period.lead_provider_metadata_for_mentees.update!(ect_assigned_mentor_latest_school_period_id: nil)
          end
        end

        raise "Unable to remove teacher #{teacher.id}" unless RemoveTeacher.new(teacher.id).call
      end
    end
  end
end
