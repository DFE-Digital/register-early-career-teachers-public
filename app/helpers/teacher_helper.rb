module TeacherHelper
  # @param teacher [Teacher]
  def teacher_full_name(teacher)
    ::Teachers::Name.new(teacher).full_name
  end

  def teacher_full_name_in_trs(teacher)
    ::Teachers::Name.new(teacher).full_name_in_trs
  end

  def full_name_in_trs_different?(teacher)
    return if teacher.blank?

    corrected_name = teacher.corrected_name
    trs_name = teacher_full_name_in_trs(teacher)

    corrected_name.present? && trs_name.present? && corrected_name != trs_name
  end

  # @param teacher [Teacher]
  def teacher_trn(teacher)
    (teacher.trnless?) ? "TRN: none" : "TRN: #{teacher.trn}"
  end

  # @param teacher [Teacher]
  def teacher_induction_start_date(teacher)
    Induction::TeacherInformation.new(teacher).formatted_induction_start_date
  end

  # @param teacher [Teacher]
  def teacher_induction_programme(teacher)
    Induction::TeacherInformation.new(teacher).induction_programme
  end

  # @param teacher [Teacher]
  def teacher_induction_ab_name(teacher)
    Induction::TeacherInformation.new(teacher).appropriate_body_name
  end
end
