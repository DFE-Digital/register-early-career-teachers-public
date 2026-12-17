# the `Teacher.ect_first_became_eligible_for_training_at` cannot be changed once set so son-of-patch cannot
# update the value without modificiations so handling separately here as a special case.
#

author = Events::SystemAuthor.new

Teacher
  .where(trs_induction_status: %w[RequiredToComplete None])
  .where.not(ect_first_became_eligible_for_training_at: nil)
  .where.missing(:induction_periods)
  .joins(:ect_at_school_periods)
  .joins("LEFT JOIN events ON events.teacher_id = teachers.id AND (events.heading = 'DQT data import rejected' OR events.event_type = 'teacher_trs_deactivated')")
  .where("events.id is null")
  .distinct
  .find_each do |teacher|
    ActiveRecord::Base.transaction do
      teacher.ect_first_became_eligible_for_training_at = nil
      modifications = teacher.changes
      teacher.save!(validate: false)

      Events::Record.record_teacher_ect_first_became_eligible_for_training_reset_event!(author:, teacher:, modifications:)
    end
  end
