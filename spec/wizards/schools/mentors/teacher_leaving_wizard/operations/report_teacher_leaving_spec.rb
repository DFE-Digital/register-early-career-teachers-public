RSpec.describe Schools::Mentors::TeacherLeavingWizard::Operations::ReportTeacherLeaving do
  subject(:operation) { described_class.new(repository: state_store.repository, step: wizard.current_step) }

  let(:wizard) do
    Schools::Mentors::TeacherLeavingWizard::Wizard.new(current_step: :check_answers, state_store:)
  end
  let(:state_store) do
    Schools::Mentors::TeacherLeavingWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      mentor_at_school_period:
    )
  end
  let(:mentor_at_school_period) do
    FactoryBot.create(:mentor_at_school_period, :unfinished, started_on: Date.new(2024, 9, 1))
  end
  let(:author) { FactoryBot.build(:school_user, school_urn: mentor_at_school_period.school.urn) }
  let(:finish) { instance_double(MentorAtSchoolPeriods::Finish, finish_periods_at_reported_school!: true) }

  before do
    state_store.write(leaving_on: "2025-02-01")
    allow(wizard).to receive(:author).and_return(author)
  end

  context "when the leaving is reported" do
    it "finishes the mentor's periods at this school and records the completed report" do
      allow(MentorAtSchoolPeriods::Finish).to receive(:new).and_return(finish)

      expect(operation.execute).to eq(success: true)
      expect(state_store).to be_leaving_reported
      expect(MentorAtSchoolPeriods::Finish).to have_received(:new).with(
        teacher: mentor_at_school_period.teacher,
        finished_on: Date.new(2025, 2, 1),
        author:,
        reported_by_school_id: mentor_at_school_period.school_id
      )
      expect(finish).to have_received(:finish_periods_at_reported_school!)
    end
  end

  context "when finishing the periods raises" do
    it "does not record a completed report" do
      allow(MentorAtSchoolPeriods::Finish).to receive(:new).and_return(finish)
      allow(finish).to receive(:finish_periods_at_reported_school!).and_raise(ActiveRecord::RecordInvalid)

      expect { operation.execute }.to raise_error(ActiveRecord::RecordInvalid)
      expect(state_store).not_to be_leaving_reported
    end
  end
end
