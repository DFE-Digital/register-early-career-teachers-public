module API::MentorshipTeacherArgs
  def self.mentor_attr_from(identifier)
    if looks_like_a_trn?(identifier)
      "mentor_trn"
    else
      "mentor_id"
    end
  end

  def self.mentee_attr_from(identifier)
    if looks_like_a_trn?(identifier)
      "mentee_trn"
    else
      "mentee_id"
    end
  end

  def self.teacher_args_from(identifier)
    if looks_like_a_trn?(identifier)
      { trn: identifier }
    else
      { api_id: identifier }
    end
  end

  def self.looks_like_a_trn?(value)
    value.to_s.match?(Teacher::TRN_FORMAT)
  end
end
