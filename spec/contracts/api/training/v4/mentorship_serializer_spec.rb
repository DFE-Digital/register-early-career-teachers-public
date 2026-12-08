RSpec.describe API::Training::V4::MentorshipSerializer do
  subject(:serialized_mentorship) { JSON.parse(described_class.render(mentorship)) }

  let(:event) { FactoryBot.build(:event, metadata: { payload: Event::Payloads::Mentorship.from(mentorship_period, lead_provider_id: lead_provider.id).as_payload }, happened_at: 1.day.ago) }
  let(:lead_provider) { FactoryBot.create(:lead_provider) }
  let(:mentorship_period) { FactoryBot.build(:mentorship_period, mentee:, mentor:) }
  let(:teacher) { FactoryBot.build(:teacher, :with_corrected_name) }
  let(:mentee) { FactoryBot.build(:ect_at_school_period) }
  let(:mentor) { FactoryBot.build(:mentor_at_school_period, school: mentee.school, started_on: mentee.started_on, teacher:) }
  let(:mentorship) { event.payload_as(Event::Payloads::Mentorship) }

  it "serializes the mentorship" do
    expect(serialized_mentorship).to eq(
      "id" => mentorship_period.api_id,
      "started_on" => mentorship.started_on.iso8601,
      "finished_on" => mentorship.finished_on.iso8601,
      "updated_at" => event.happened_at.utc.rfc3339,
      "school_urn" => mentee.school.urn.to_s,
      "mentor_trn" => mentor.teacher.trn,
      "mentee_trn" => mentee.teacher.trn,
      "mentee_id" => mentee.teacher.api_id,
      "mentor_id" => mentor.teacher.api_id,
      "mentor_email" => mentor.email,
      "mentor_full_name" => mentor.teacher.full_name,
      "mentorship_status" => "no-access-required",
      "mentorship_status_reason" => "mentorship-expired"
    )
  end
end
