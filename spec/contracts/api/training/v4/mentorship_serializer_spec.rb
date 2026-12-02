RSpec.describe API::Training::V4::MentorshipSerializer do
  subject(:serialized_mentorship) { JSON.parse(described_class.render(mentorship, view:)) }

  let(:view) { :default }
  let(:event) { FactoryBot.create(:event, mentorship_period:, happened_at: 1.day.ago) }
  let(:mentorship_period) { FactoryBot.create(:mentorship_period, mentee:, mentor:) }
  let(:teacher) { FactoryBot.create(:teacher, :with_corrected_name) }
  let(:mentee) { FactoryBot.create(:ect_at_school_period) }
  let(:mentor) { FactoryBot.create(:mentor_at_school_period, school: mentee.school, started_on: mentee.started_on, teacher:) }
  let(:mentorship) { mentorship_period }

  it "serializes the mentorship" do
    expect(serialized_mentorship).to eq(
      "id" => mentorship.api_id,
      "started_on" => mentorship.started_on.iso8601,
      "finished_on" => mentorship.finished_on.iso8601,
      "updated_at" => mentorship.updated_at.utc.rfc3339,
      "school_urn" => mentee.school.urn.to_s,
      "mentor_trn" => mentor.teacher.trn,
      "mentee_trn" => mentee.teacher.trn,
      "mentee_id" => mentee.teacher.api_id,
      "mentor_id" => mentor.teacher.api_id,
      "mentor_email" => mentor.email,
      "mentor_full_name" => mentor.teacher.full_name
    )
  end

  context "when serializing a reaction" do
    let(:mentorship) { mentorship_period }
    let(:view) { :reaction }

    it "serializes the mentorship without an updated_at timestamp" do
      expect(serialized_mentorship).not_to have_key("updated_at")
    end
  end

  describe ".dependencies" do
    subject { described_class.dependencies }

    it { is_expected.to eq([{ mentee: %i[teacher school], mentor: :teacher }]) }
  end
end
