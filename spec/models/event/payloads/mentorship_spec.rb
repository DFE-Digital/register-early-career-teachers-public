RSpec.describe Event::Payloads::Mentorship do
  let(:lead_provider) { FactoryBot.create(:lead_provider) }

  describe ".dependencies" do
    let(:school) { FactoryBot.create(:school) }
    let(:school_partnership) { FactoryBot.create(:school_partnership, school:) }
    let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, school:) }
    let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, :unfinished, school:, started_on: ect_at_school_period.started_on) }
    let!(:ect_training_period) do
      FactoryBot.create(:training_period, ect_at_school_period:, school_partnership:, started_on: ect_at_school_period.started_on, finished_on: nil)
    end
    let!(:mentor_training_period) do
      FactoryBot.create(:training_period, :for_mentor, mentor_at_school_period:, school_partnership:, started_on: mentor_at_school_period.started_on, finished_on: nil)
    end
    let(:mentorship_period) do
      FactoryBot.create(:mentorship_period, mentee: ect_at_school_period, mentor: mentor_at_school_period, started_on: ect_at_school_period.started_on, finished_on: nil)
    end

    it "includes all associations required by .from" do
      mentorship_with_dependencies = MentorshipPeriod
        .strict_loading
        .includes(described_class.dependencies)
        .find(mentorship_period.id)

      expect { described_class.from(mentorship_with_dependencies, lead_provider_id: lead_provider.id) }.not_to raise_error
    end
  end

  describe ".from" do
    subject(:mentorship) { described_class.from(mentorship_period, lead_provider_id: lead_provider.id) }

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
        mentorship_status: "no-access-required",
        mentorship_status_reason: "mentorship-expired",
        updated_at: nil
      )
    end
  end

  describe "#initialize" do
    subject(:mentorship) { described_class.new(event, **attributes) }

    let(:attributes) { {} }
    let(:mentorship_period) { FactoryBot.build(:mentorship_period) }
    let(:event) { FactoryBot.build(:event, happened_at: 1.day.ago, metadata: { payload: described_class.from(mentorship_period, lead_provider_id: lead_provider.id).as_payload }) }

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
    let(:mentorship) { described_class.from(mentorship_period, lead_provider_id: lead_provider.id) }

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
          "mentor_full_name" => mentorship_period.mentor.teacher.full_name,
          "mentorship_status" => "no-access-required",
          "mentorship_status_reason" => "mentorship-expired"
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
