RSpec.describe Schools::Mentors::TeacherLeavingWizard::Steps::ConfirmationStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:wizard) do
    Schools::Mentors::TeacherLeavingWizard::Wizard.new(current_step: :confirmation, state_store:)
  end
  let(:state_store) do
    Schools::Mentors::TeacherLeavingWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      mentor_at_school_period:
    )
  end
  let(:mentor_at_school_period) do
    FactoryBot.create(:mentor_at_school_period, started_on: Date.new(2024, 9, 1), finished_on:)
  end
  let(:name) { Teachers::Name.new(mentor_at_school_period.teacher).full_name }

  around do |example|
    travel_to(Date.new(2025, 1, 1)) { example.run }
  end

  context "when the saved leaving date is in the future" do
    let(:finished_on) { Date.new(2025, 2, 1) }

    it "says the mentor will be removed, with the training message" do
      expect(current_step).to have_attributes(
        leaving_date: finished_on,
        heading_title: "#{name} will be removed from your school’s mentor list after 1 February 2025",
        training_heading: "If #{name} is doing mentor training",
        training_message: "They should continue with their current training programme until their leaving date."
      )
      expect(current_step.notification_message).to start_with("We’ll let their lead provider know")
    end
  end

  context "when the saved leaving date is today" do
    let(:finished_on) { Date.new(2025, 1, 1) }

    it "says the mentor has been removed, without the training message" do
      expect(current_step).to have_attributes(
        heading_title: "#{name} has been removed from your school’s mentor list",
        training_heading: nil,
        training_message: nil
      )
      expect(current_step.notification_message).to start_with("We’ll let #{name}’s lead provider know")
    end
  end

  context "when the saved leaving date is in the past" do
    let(:finished_on) { Date.new(2024, 12, 1) }

    it "says the mentor has been removed" do
      expect(current_step.heading_title).to eq("#{name} has been removed from your school’s mentor list")
    end
  end

  context "when the store holds a different date" do
    let(:finished_on) { Date.new(2025, 2, 1) }

    before { state_store.write(leaving_on: "2025-03-01") }

    it "uses the saved leaving date" do
      expect(current_step.leaving_date).to eq(finished_on)
    end
  end
end
