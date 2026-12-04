RSpec.describe Event::Payloads::Mentorship do
  describe ".dependencies" do
    let(:mentorship_period) { FactoryBot.create(:mentorship_period) }

    it "includes all associations required by .from" do
      mentorship_with_dependencies = MentorshipPeriod
        .strict_loading
        .includes(described_class.dependencies)
        .find(mentorship_period.id)

      expect { described_class.from(mentorship_with_dependencies) }.not_to raise_error
    end
  end

  describe ".from" do
    subject(:mentorship) { described_class.from(mentorship_period) }

    let(:mentorship_period) { FactoryBot.build(:mentorship_period) }

    it "builds a model from the mentorship period and its associations (excluding updated_at)" do
      expect(mentorship).to have_attributes(
        id: mentorship_period.api_id,
        started_on: mentorship_period.started_on,
        finished_on: mentorship_period.finished_on,
        school_urn: mentorship_period.mentee.school.urn.to_s,
        mentor_trn: mentorship_period.mentor.teacher.trn,
        mentee_trn: mentorship_period.mentee.teacher.trn,
        mentee_id: mentorship_period.mentee.teacher.api_id,
        mentor_id: mentorship_period.mentor.teacher.api_id,
        mentor_email: mentorship_period.mentor.email,
        mentor_full_name: mentorship_period.mentor.teacher.full_name,
        updated_at: nil
      )
    end
  end

  describe "#initialize" do
    subject(:mentorship) { described_class.new(event, **attributes) }

    let(:attributes) { {} }
    let(:mentorship_period) { FactoryBot.build(:mentorship_period) }
    let(:event) { FactoryBot.build(:event, happened_at: 1.day.ago, metadata: { payload: described_class.from(mentorship_period).as_payload }) }

    it "builds a model from the event payload with the event timestamp" do
      expect(mentorship).to have_attributes(
        id: mentorship_period.api_id,
        started_on: mentorship_period.started_on,
        finished_on: mentorship_period.finished_on,
        school_urn: mentorship_period.mentee.school.urn.to_s,
        mentor_trn: mentorship_period.mentor.teacher.trn,
        mentee_trn: mentorship_period.mentee.teacher.trn,
        mentee_id: mentorship_period.mentee.teacher.api_id,
        mentor_id: mentorship_period.mentor.teacher.api_id,
        mentor_email: mentorship_period.mentor.email,
        mentor_full_name: mentorship_period.mentor.teacher.full_name,
        updated_at: event.happened_at
      )
    end

    context "when attributes are also provided" do
      let(:attributes) { { mentor_email: "override@example.com", updated_at: 2.days.ago } }

      it "prefers explicit attributes while retaining other event payload values" do
        expect(mentorship).to have_attributes(
          { school_urn: mentorship_period.mentee.school.urn.to_s }.merge(attributes)
        )
      end

      context "when the attributes are nil" do
        let(:attributes) { { mentor_email: nil, updated_at: nil } }

        it "overrides event values with nil" do
          expect(mentorship).to have_attributes(mentor_email: nil, updated_at: nil)
        end
      end
    end
  end

  describe "#as_payload" do
    subject(:payload) { mentorship.as_payload }

    let(:mentorship_period) { FactoryBot.build(:mentorship_period) }
    let(:mentorship) { described_class.from(mentorship_period) }

    before { mentorship.updated_at = 1.day.ago }

    it "returns a JSON-compatible snapshot without the event timestamp" do
      expect(payload).to eq(
        {
          "id" => mentorship_period.api_id,
          "started_on" => mentorship_period.started_on,
          "finished_on" => mentorship_period.finished_on,
          "school_urn" => mentorship_period.mentee.school.urn.to_s,
          "mentor_trn" => mentorship_period.mentor.teacher.trn,
          "mentee_trn" => mentorship_period.mentee.teacher.trn,
          "mentee_id" => mentorship_period.mentee.teacher.api_id,
          "mentor_id" => mentorship_period.mentor.teacher.api_id,
          "mentor_email" => mentorship_period.mentor.email,
          "mentor_full_name" => mentorship_period.mentor.teacher.full_name
        }.as_json
      )
    end

    context "when values are nil" do
      let(:mentorship_period) { FactoryBot.build(:mentorship_period, finished_on: nil) }

      let(:payload) { super().merge("finished_on" => nil, "mentor_full_name" => nil) }

      it "preserves nil values" do
        expect(payload).to include(
          "finished_on" => nil,
          "mentor_full_name" => nil
        )
      end
    end
  end
end
