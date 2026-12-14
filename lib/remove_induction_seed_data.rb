class RemoveInductionSeedData
  # remove teachers from the reserved TRN prefix ranges for ECT Manager (90), Mosaic (91) and DfE (99)
  def self.remove_teachers(search: "trn SIMILAR TO '9(0|1|9)_____'")
    raise RuntimeError "Cannot clear seed data in production!" if Rails.env.production?

    Teacher.transaction do
      Teacher.where(search).find_each do |teacher|
        Declaration.where(training_period_id: teacher.training_periods.select(:id)).find_each(&:destroy!)
        raise RuntimeError "Unable to remove teacher #{teacher.id}" unless RemoveTeacher.new(teacher.id).call
      end
    end
  end
end
