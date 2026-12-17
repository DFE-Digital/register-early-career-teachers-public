RSpec.describe Schools::ECTs::ChangeAppropriateBodyWizard::Steps::EditStep, type: :model do
  subject(:current_step) { wizard.current_step }

  let(:school) { FactoryBot.create(:school) }
  let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, school:, school_reported_appropriate_body:) }
  let(:school_reported_appropriate_body) { FactoryBot.create(:appropriate_body_period) }
  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let(:state_store) do
    Schools::ECTs::ChangeAppropriateBodyWizard::StateStore.new(
      repository: DfE::Wizard::Repository::InMemory.new,
      ect_at_school_period:
    )
  end
  let(:params) { { appropriate_body_id: appropriate_body_period.id.to_s } }
  let(:wizard) do
    Schools::ECTs::ChangeAppropriateBodyWizard::Wizard.new(
      current_step: :edit,
      current_step_params: { edit: params },
      state_store:
    )
  end

  describe ".permitted_params" do
    it "returns the permitted parameters" do
      expect(described_class.permitted_params).to contain_exactly(:appropriate_body_id, :appropriate_body_type)
    end
  end

  describe "validation" do
    context "when appropriate body is blank" do
      let(:params) { { appropriate_body_id: "", appropriate_body_type: } }

      context "when the appropriate body type is national" do
        let(:school) { FactoryBot.create(:school, :independent) }
        let!(:istip) { FactoryBot.create(:appropriate_body_period, :istip) }
        let(:appropriate_body_type) { "national" }

        it "is valid" do
          expect(current_step).to be_valid
          expect(current_step.appropriate_body_id).to eq(istip.id.to_s)
        end
      end

      context "when the appropriate body type is not national" do
        let(:appropriate_body_type) { "" }

        it "is invalid" do
          expect(current_step).to be_invalid
          expect(current_step.errors.messages_for(:appropriate_body_id)).to contain_exactly(
            "Select the appropriate body which will be supporting the ECT's induction"
          )
        end
      end
    end

    context "when the appropriate body is valid" do
      let(:params) { { appropriate_body_id: appropriate_body_period.id.to_s } }

      it "is valid" do
        expect(current_step).to be_valid
      end
    end
  end

  describe "saving" do
    it "persists the selected body ID only" do
      expect(wizard.save_current_step).to be(true)
      expect(state_store.appropriate_body_id).to eq(appropriate_body_period.id.to_s)
      expect(state_store[:appropriate_body_type]).to be_nil
    end

    context "when the school is independent and national is selected" do
      let(:school) { FactoryBot.create(:school, :independent) }
      let!(:istip) { FactoryBot.create(:appropriate_body_period, :istip) }
      let(:params) do
        {
          appropriate_body_id: "",
          appropriate_body_type: "national"
        }
      end

      it "selects ISTIP and persists only its ID" do
        expect(wizard.save_current_step).to be(true)
        expect(current_step.appropriate_body_type).to eq("national")
        expect(current_step.serializable_data).not_to have_key("appropriate_body_type")
        expect(state_store.appropriate_body_id).to eq(istip.id.to_s)
        expect(state_store[:appropriate_body_type]).to be_nil
      end
    end

    context "when the school is state-funded and national is selected" do
      let(:school) { FactoryBot.create(:school, :state_funded) }
      let(:params) do
        {
          appropriate_body_id: "",
          appropriate_body_type: "national"
        }
      end

      it "does not apply the ISTIP override" do
        expect(wizard.save_current_step).to be(false)
      end
    end
  end

  describe "#appropriate_bodies_except_current" do
    let!(:other_appropriate_body_period) { FactoryBot.create(:appropriate_body_period, :teaching_school_hub) }
    let!(:inactive_appropriate_body_period) { FactoryBot.create(:appropriate_body_period, :teaching_school_hub, :inactive) }
    let!(:national_appropriate_body_period) { FactoryBot.create(:appropriate_body_period, :istip) }

    it "does not include inactive appropriate bodies" do
      expect(current_step.appropriate_bodies_except_current).not_to include(inactive_appropriate_body_period)
    end

    it "does not include the current appropriate body" do
      expect(current_step.appropriate_bodies_except_current).not_to include(school_reported_appropriate_body)
    end

    it "does not include national appropriate bodies" do
      expect(current_step.appropriate_bodies_except_current).not_to include(national_appropriate_body_period)
    end

    it "returns active teaching-school-hub bodies which can be selected" do
      expect(current_step.appropriate_bodies_except_current)
        .to contain_exactly(other_appropriate_body_period, appropriate_body_period)
    end

    context "when the current appropriate body is nil" do
      let(:school_reported_appropriate_body) { nil }

      it "does not include inactive appropriate bodies" do
        expect(current_step.appropriate_bodies_except_current).not_to include(inactive_appropriate_body_period)
      end

      it "does not include national appropriate bodies" do
        expect(current_step.appropriate_bodies_except_current).not_to include(national_appropriate_body_period)
      end

      it "returns active teaching-school-hub bodies which can be selected" do
        expect(current_step.appropriate_bodies_except_current)
          .to contain_exactly(other_appropriate_body_period, appropriate_body_period)
      end
    end
  end
end
