RSpec.describe MentorshipPeriods::Status do
  let(:school) { FactoryBot.create(:school) }
  let(:ambition_institute) { FactoryBot.create(:lead_provider, name: "Ambition Institute") }
  let(:teach_first) { FactoryBot.create(:lead_provider, name: "Teach First") }
  let(:ambition_institute_school_partnership) { FactoryBot.create(:school_partnership, :for_year, lead_provider: ambition_institute, school:) }
  let(:teach_first_school_partnership) { FactoryBot.create(:school_partnership, :for_year, lead_provider: teach_first, school:) }
  let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, school:, started_on: 1.year.ago.to_date, finished_on: nil) }
  let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, school:, started_on: 1.year.ago.to_date, finished_on: nil) }
  let(:mentorship_period) do
    FactoryBot.create(:mentorship_period, mentee: ect_at_school_period, mentor: mentor_at_school_period, started_on: 6.months.ago.to_date, finished_on: nil)
  end

  def status_for(lead_provider) = described_class.new(mentorship_period: mentorship_period.reload, lead_provider_id: lead_provider.id).call

  def make_mentor_ineligible
    mentor_at_school_period.teacher.update!(mentor_became_ineligible_for_funding_on: 1.month.ago.to_date, mentor_became_ineligible_for_funding_reason: "completed_declaration_received")
  end

  it "returns mentorship-expired when the mentorship has finished" do
    mentorship_period.update!(finished_on: Date.current)

    expect(status_for(ambition_institute)).to have_attributes(status: "no-access-required", reason: "mentorship-expired")
  end

  it "returns no-known-training when nothing is known about the mentor's training" do
    expect(status_for(ambition_institute)).to have_attributes(status: "access-and-support-only", reason: "no-known-training")
  end

  context "when the ECT has finished their training with one lead provider and moved to another" do
    let!(:ambition_institute_training_period) do
      FactoryBot.create(:training_period, :for_ect, ect_at_school_period:, school_partnership: ambition_institute_school_partnership, started_on: 1.year.ago.to_date, finished_on: 1.month.ago.to_date)
    end
    let!(:teach_first_training_period) do
      FactoryBot.create(:training_period, :for_ect, ect_at_school_period:, school_partnership: teach_first_school_partnership, started_on: 1.month.ago.to_date + 1.day, finished_on: nil)
    end

    it "returns ect-finished-training-with-provider for the old lead provider and no-known-training for the new one" do
      expect(status_for(ambition_institute)).to have_attributes(status: "no-access-required", reason: "ect-finished-training-with-provider")
      expect(status_for(teach_first)).to have_attributes(status: "access-and-support-only", reason: "no-known-training")
    end

    it "returns ect-finished-training-with-provider rather than completed-training when both apply" do
      make_mentor_ineligible

      expect(status_for(ambition_institute)).to have_attributes(status: "no-access-required", reason: "ect-finished-training-with-provider")
    end
  end

  context "when the ECT's training with the lead provider finishes today" do
    let!(:ect_training_period) do
      FactoryBot.create(:training_period, :for_ect, ect_at_school_period:, school_partnership: ambition_institute_school_partnership, started_on: 1.year.ago.to_date, finished_on: Date.current)
    end

    it "returns ect-finished-training-with-provider" do
      expect(status_for(ambition_institute)).to have_attributes(status: "no-access-required", reason: "ect-finished-training-with-provider")
    end
  end

  context "when the mentor is training with the lead provider" do
    let!(:mentor_training_period) do
      FactoryBot.create(:training_period, :for_mentor, mentor_at_school_period:, school_partnership: ambition_institute_school_partnership, started_on: 1.year.ago.to_date, finished_on: 1.month.from_now.to_date)
    end

    it "returns available-to-train for that lead provider and mentor-training-elsewhere for any other" do
      expect(status_for(ambition_institute)).to have_attributes(status: "available-to-train", reason: "available-to-train")
      expect(status_for(teach_first)).to have_attributes(status: "access-and-support-only", reason: "mentor-training-elsewhere")
    end

    it "returns completed-training when the mentor is no longer eligible for funding" do
      make_mentor_ineligible

      expect(status_for(ambition_institute)).to have_attributes(status: "access-and-support-only", reason: "completed-training")
    end
  end

  context "when the mentor's training with the lead provider starts in the future" do
    let!(:mentor_training_period) do
      FactoryBot.create(:training_period, :for_mentor, mentor_at_school_period:, school_partnership: ambition_institute_school_partnership, started_on: 1.month.from_now.to_date, finished_on: nil)
    end

    it "returns available-to-train" do
      expect(status_for(ambition_institute)).to have_attributes(status: "available-to-train", reason: "available-to-train")
    end
  end

  context "when the mentor's training has finished" do
    let!(:mentor_training_period) do
      FactoryBot.create(:training_period, :for_mentor, mentor_at_school_period:, school_partnership: ambition_institute_school_partnership, started_on: 1.year.ago.to_date, finished_on: 1.month.ago.to_date)
    end

    it "returns mentor-not-currently-training" do
      expect(status_for(ambition_institute)).to have_attributes(status: "access-and-support-only", reason: "mentor-not-currently-training")
    end
  end

  context "when the mentor's training finishes today" do
    let!(:mentor_training_period) do
      FactoryBot.create(:training_period, :for_mentor, mentor_at_school_period:, school_partnership: ambition_institute_school_partnership, started_on: 1.year.ago.to_date, finished_on: Date.current)
    end

    it "returns mentor-not-currently-training" do
      expect(status_for(ambition_institute)).to have_attributes(status: "access-and-support-only", reason: "mentor-not-currently-training")
    end
  end

  context "when the mentor only has an expression of interest with the lead provider" do
    let(:ambition_institute_framework_agreement) { FactoryBot.create(:framework_agreement, lead_provider: ambition_institute) }
    let!(:mentor_training_period) do
      FactoryBot.create(
        :training_period, :for_mentor, :with_only_expression_of_interest,
        mentor_at_school_period:,
        expression_of_interest: ambition_institute_framework_agreement,
        started_on: 1.year.ago.to_date,
        finished_on: nil
      )
    end

    it "returns mentor-training-elsewhere" do
      expect(status_for(ambition_institute)).to have_attributes(status: "access-and-support-only", reason: "mentor-training-elsewhere")
    end
  end
end
