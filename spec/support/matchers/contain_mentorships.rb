RSpec::Matchers.define :contain_mentorships do |mentorship_periods, updated_at:|
  match do |response|
    expected = mentorship_periods.map do |mentorship_period|
      a_hash_including(
        "id" => mentorship_period.api_id,
        "updated_at" => updated_at.utc.iso8601,
        "started_on" => mentorship_period.started_on.iso8601,
        "finished_on" => mentorship_period.finished_on&.iso8601,
        "school_urn" => mentorship_period.mentee.school.urn.to_s,
        "mentor_trn" => mentorship_period.mentor.teacher.trn,
        "mentee_trn" => mentorship_period.mentee.teacher.trn,
        "mentee_id" => mentorship_period.mentee.teacher.api_id,
        "mentor_id" => mentorship_period.mentor.teacher.api_id,
        "mentor_email" => mentorship_period.mentor.email,
        "mentor_full_name" => mentorship_period.mentor.teacher.full_name,
        "mentorship_status" => "no-access-required",
        "mentorship_status_reason" => "mentorship-expired"
      )
    end

    match_array(expected).matches?(response.parsed_body)
  end
end
