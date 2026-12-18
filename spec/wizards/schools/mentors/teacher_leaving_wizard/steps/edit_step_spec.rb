RSpec.describe Schools::Mentors::TeacherLeavingWizard::Steps::EditStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:wizard) do
    Schools::Mentors::TeacherLeavingWizard::Wizard.new(
      current_step: :edit,
      current_step_params: ActionController::Parameters.new(edit: params),
      state_store:
    )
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
  let(:teacher_name) { Teachers::Name.new(mentor_at_school_period.teacher).full_name }
  let(:params) { date_params(year: "2025", month: "3", day: "1") }
  let(:validator) { instance_double(Schools::Validation::PeriodBoundary) }

  around do |example|
    travel_to(Date.new(2025, 1, 1)) { example.run }
  end

  def date_params(year:, month:, day:)
    { "leaving_on(1i)" => year, "leaving_on(2i)" => month, "leaving_on(3i)" => day }
  end

  describe ".permitted_params" do
    it "returns the date parts" do
      expect(described_class.permitted_params).to contain_exactly(:"leaving_on(1i)", :"leaving_on(2i)", :"leaving_on(3i)")
    end
  end

  describe "#leaving_on" do
    it "is the submitted date as a hash" do
      expect(current_step.leaving_on).to eq(1 => 2025, 2 => 3, 3 => 1)
    end

    context "when the date comes from the store" do
      let(:params) { {} }

      before { state_store.write(leaving_on: "2025-03-01") }

      it "is the stored date as a hash" do
        expect(current_step.leaving_on).to eq(1 => 2025, 2 => 3, 3 => 1)
      end
    end
  end

  describe "validations" do
    context "when the date is blank" do
      let(:params) { date_params(year: "", month: "", day: "") }

      it { is_expected.to have_error(:leaving_on, "Enter the date the teacher left or will be leaving your school") }
    end

    context "when the date is not a real date" do
      let(:params) { date_params(year: "2025", month: "2", day: "30") }

      it { is_expected.to have_error(:leaving_on, "Enter the date in the correct format, for example 30 06 2001") }
    end

    context "when the date is more than 4 months in the future" do
      let(:params) { date_params(year: "2025", month: "5", day: "2") }

      it { is_expected.to have_error(:leaving_on, "Enter a date no further than 4 months from today") }
    end

    context "when the date is exactly 4 months in the future" do
      let(:params) { date_params(year: "2025", month: "5", day: "1") }

      it { is_expected.to be_valid }
    end

    context "when the date clashes with the mentor at school period" do
      before do
        allow(Schools::Validation::PeriodBoundary).to receive(:new).and_return(validator)
        allow(validator).to receive_messages(
          valid?: false,
          type: "teaching",
          started_on_formatted: "1 September 2024",
          earliest_valid_input_date_formatted: "2 September 2024"
        )
      end

      it "names the period and its start date" do
        expect(current_step).to have_error(
          :leaving_on,
          "Our records show that #{teacher_name} started teaching at your school on 1 September 2024. Enter a date after 2 September 2024."
        )
      end
    end

    context "when the date clashes with the latest training period" do
      before do
        allow(Schools::Validation::PeriodBoundary).to receive(:new).and_return(validator)
        allow(validator).to receive_messages(
          valid?: false,
          type: "their latest training",
          started_on_formatted: "31 December 2024",
          earliest_valid_input_date_formatted: "1 January 2025"
        )
      end

      it "names the training period and its start date" do
        expect(current_step).to have_error(
          :leaving_on,
          "Our records show that #{teacher_name} started their latest training at your school on 31 December 2024. Enter a date after 1 January 2025."
        )
      end
    end

    context "when the date does not clash with any periods" do
      before do
        allow(Schools::Validation::PeriodBoundary).to receive(:new).and_return(validator)
        allow(validator).to receive(:valid?).and_return(true)
      end

      it { is_expected.to be_valid }
    end
  end

  describe "saving the edit step" do
    context "when the date is invalid" do
      let(:params) { date_params(year: "", month: "", day: "") }

      it "does not store a date" do
        expect { wizard.save_current_step }.not_to change(state_store, :leaving_on)
      end

      it "is falsy" do
        expect(wizard.save_current_step).to be_falsy
      end
    end

    context "when the date is valid" do
      it "stores the date" do
        expect { wizard.save_current_step }.to change(state_store, :leaving_on).from(nil).to("2025-03-01")
      end

      it "is truthy" do
        expect(wizard.save_current_step).to be_truthy
      end
    end
  end
end
