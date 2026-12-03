class RemoveInductionSeedData
  def self.remove_teachers(search: "trn SIMILAR TO '9(0|1)_____'")
    raise RuntimeError "Cannot clear seed data in production!" if Rails.env.production?

    Teacher.where(search).find_each do |teacher|
      RemoveTeacher.new(teacher.id).call
    end
  end
end
