RSpec.describe RemoveTeacher, :aggregate_failures do
  subject(:remove_teacher) { described_class.new(teacher.id) }

  let!(:teacher) { FactoryBot.create(:teacher) }
  let!(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, teacher:) }
  let!(:training_period) { FactoryBot.create(:training_period, ect_at_school_period:) }
  let!(:declaration) { FactoryBot.create(:declaration, training_period:) }

  it "#has_many_associations" do
    expect(remove_teacher.has_many_associations).to eq(%i[
      appropriate_body_periods
      ect_at_school_periods
      ect_declarations
      ect_training_periods
      events
      induction_extensions
      induction_periods
      lead_provider_metadata
      lead_provider_metadata_for_mentees
      mentor_at_school_periods
      mentor_declarations
      mentor_training_periods
      teacher_id_changes
    ])
  end

  describe "#call" do
    let!(:first_appropriate_body) { FactoryBot.create(:appropriate_body_period) }

    let!(:second_appropriate_body) { FactoryBot.create(:appropriate_body_period) }

    let!(:induction_period) do
      FactoryBot.create(:induction_period,
                        teacher:,
                        appropriate_body_period: first_appropriate_body)
    end

    let!(:ongoing_induction_period) do
      FactoryBot.create(:induction_period, :unfinished,
                        teacher:,
                        appropriate_body_period: second_appropriate_body,
                        started_on: 1.week.ago)
    end

    let!(:other_teacher) { FactoryBot.create(:teacher) }

    let!(:passed_induction_period) do
      FactoryBot.create(:induction_period, :pass,
                        teacher: other_teacher,
                        appropriate_body_period: second_appropriate_body)
    end

    before do
      FactoryBot.create(:event,
                        teacher:,
                        appropriate_body_period: first_appropriate_body)

      FactoryBot.create(:event,
                        teacher:,
                        appropriate_body_period: second_appropriate_body)

      FactoryBot.create(:event,
                        teacher: other_teacher,
                        appropriate_body_period: second_appropriate_body)
    end

    describe "unrelated records" do
      before do
        FactoryBot.create(:api_token)
        FactoryBot.create(:contract_period)
        FactoryBot.create(:delivery_partner)
        FactoryBot.create(:gias_school)
        FactoryBot.create(:lead_provider)
        FactoryBot.create(:school)
        FactoryBot.create(:statement)
        FactoryBot.create(:user)
      end

      it do
        expect {
          remove_teacher.call
        }.to not_change(AppropriateBodyPeriod, :count)
          .and not_change(API::Token, :count)
          .and not_change(ContractPeriod, :count)
          .and not_change(DeliveryPartner, :count)
          .and not_change(GIAS::School, :count)
          .and not_change(LeadProvider, :count)
          .and not_change(School, :count)
          .and not_change(Statement, :count)
          .and not_change(User, :count)
      end
    end

    it "removes teacher and training data" do
      # Original
      expect(Teacher.count).to eq(2)
      expect(InductionPeriod.count).to eq(3)
      expect(AppropriateBodyPeriod.count).to eq(2)
      expect(Event.count).to eq(3)

      # Remove
      remove_teacher.call

      # Targeted
      expect { Teacher.find(teacher.id) }.to raise_error(ActiveRecord::RecordNotFound)
      expect { InductionPeriod.find(induction_period.id) }.to raise_error(ActiveRecord::RecordNotFound)
      expect { InductionPeriod.find(ongoing_induction_period.id) }.to raise_error(ActiveRecord::RecordNotFound)

      # Ignored
      expect(Teacher.find(other_teacher.id)).to be_a(Teacher)
      expect(InductionPeriod.find(passed_induction_period.id)).to be_an(InductionPeriod)

      # Result
      expect(Teacher.count).to eq(1)
      expect(InductionPeriod.count).to eq(1)
      expect(AppropriateBodyPeriod.count).to eq(2)
      expect(Event.count).to eq(1)
    end

    context "when there is a declaration" do
      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, teacher:) }
      let(:training_period) { FactoryBot.create(:training_period, ect_at_school_period:) }

      context "when the declaration has eligible, payable or paid status" do
        %w[eligible payable paid].each do |payment_status|
          let!(:declaration) { FactoryBot.create(:declaration, payment_status.to_sym, training_period:) }

          it "does not remove the teacher" do
            expect {
              remove_teacher.call
            }.to raise_error(ActiveRecord::RecordNotDestroyed)
          end
        end
      end

      context "when the declaration has no_payment or voided status" do
        %w[no_payment voided].each do |payment_status|
          let!(:declaration) { FactoryBot.create(:declaration, payment_status.to_sym, training_period:) }

          it "does remove the teacher" do
            expect {
              remove_teacher.call
            }.to change(Teacher, :count).by(-1)
          end
        end
      end
    end
  end
end
