RSpec.describe Schools::Mentors::TeacherLeavingWizard::Steps::CheckAnswersStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:wizard) do
    Schools::Mentors::TeacherLeavingWizard::Wizard.new(current_step: :check_answers, state_store:)
  end
  let(:state_store) do
    Schools::Mentors::TeacherLeavingWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      mentor_at_school_period:
    )
  end
  let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, :unfinished) }
  let(:name) { Teachers::Name.new(mentor_at_school_period.teacher).full_name }

  around do |example|
    travel_to(Date.new(2025, 1, 1)) { example.run }
  end

  before { state_store.write(leaving_on:) }

  context "when the date is today" do
    let(:leaving_on) { "2025-01-01" }

    it "uses the present tense" do
      expect(current_step).to have_attributes(
        leaving_today_or_in_future?: true,
        heading_title: "Confirm that #{name} is leaving your school permanently",
        leaving_statement: "You’ve told us that #{name} is leaving your school on 1 January 2025.",
        edit_warning_statement: "You will not be able to view or edit #{name}’s details after 1 January 2025."
      )
    end
  end

  context "when the date is in the future" do
    let(:leaving_on) { "2025-02-01" }

    it "uses the present tense" do
      expect(current_step).to have_attributes(
        leaving_today_or_in_future?: true,
        heading_title: "Confirm that #{name} is leaving your school permanently",
        leaving_statement: "You’ve told us that #{name} is leaving your school on 1 February 2025.",
        edit_warning_statement: "You will not be able to view or edit #{name}’s details after 1 February 2025."
      )
    end
  end

  context "when the date is in the past" do
    let(:leaving_on) { "2024-12-01" }

    it "uses the past tense" do
      expect(current_step).to have_attributes(
        leaving_today_or_in_future?: false,
        heading_title: "Confirm that #{name} has left your school permanently",
        leaving_statement: "You’ve told us that #{name} left your school on 1 December 2024.",
        edit_warning_statement: "You will not be able to view or edit #{name}’s details."
      )
    end
  end
end
