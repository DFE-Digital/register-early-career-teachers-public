RSpec.describe RemoveInductionSeedData, :aggregate_failures do
  describe ".remove_teachers" do
    let!(:ect_manager_teacher) { FactoryBot.create(:teacher, trn: "9012345") }
    let!(:mosaic_teacher) { FactoryBot.create(:teacher, trn: "9112345") }
    let!(:dfe_teacher) { FactoryBot.create(:teacher, trn: "9912345") }
    let!(:other_teacher) { FactoryBot.create(:teacher, trn: "1234567") }
    let!(:other_reserved_teacher) { FactoryBot.create(:teacher, trn: "9212345") }

    it "removes teachers in the reserved 90, 91 and 99 TRN ranges only" do
      described_class.remove_teachers

      expect(Teacher.exists?(ect_manager_teacher.id)).to be false
      expect(Teacher.exists?(mosaic_teacher.id)).to be false
      expect(Teacher.exists?(dfe_teacher.id)).to be false
      expect(Teacher.exists?(other_teacher.id)).to be true
      expect(Teacher.exists?(other_reserved_teacher.id)).to be true
    end

    it "only removes teachers matching a custom search" do
      described_class.remove_teachers(search: "trn SIMILAR TO '91_____'")

      expect(Teacher.exists?(mosaic_teacher.id)).to be false
      expect(Teacher.exists?(ect_manager_teacher.id)).to be true
      expect(Teacher.exists?(dfe_teacher.id)).to be true
    end

    context "when a teacher has declarations" do
      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, teacher: ect_manager_teacher) }
      let(:training_period) { FactoryBot.create(:training_period, ect_at_school_period:) }
      let!(:declaration) { FactoryBot.create(:declaration, training_period:) }

      it "removes the declarations along with the teacher" do
        described_class.remove_teachers

        expect(Declaration.exists?(declaration.id)).to be false
        expect(Teacher.exists?(ect_manager_teacher.id)).to be false
      end
    end

    context "when a mentor is referenced by a retained mentee's metadata" do
      let!(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, teacher: ect_manager_teacher) }
      let!(:mentee_metadata) do
        FactoryBot.create(:teacher_lead_provider_metadata,
                          teacher: other_teacher,
                          ect_assigned_mentor_latest_school_period: mentor_at_school_period)
      end

      it "removes the mentor and clears the reference without removing the mentee's metadata" do
        described_class.remove_teachers

        expect(Teacher.exists?(ect_manager_teacher.id)).to be false
        expect(MentorAtSchoolPeriod.exists?(mentor_at_school_period.id)).to be false
        expect(Teacher.exists?(other_teacher.id)).to be true
        expect(mentee_metadata.reload.ect_assigned_mentor_latest_school_period_id).to be_nil
      end

      it "advances the affected mentee's API timestamp", :with_touches do
        travel 1.minute do
          expect {
            described_class.remove_teachers
          }.to change { other_teacher.reload.api_updated_at }.to(Time.current)
            .and(not_change { other_reserved_teacher.reload.api_updated_at })
        end
      end
    end

    context "when a teacher cannot be removed" do
      before do
        allow(RemoveTeacher).to receive(:new).and_call_original
        allow(RemoveTeacher).to receive(:new).with(mosaic_teacher.id)
          .and_return(instance_double(RemoveTeacher, call: false))
      end

      it "raises and rolls back all removals" do
        expect { described_class.remove_teachers }
          .to raise_error(RuntimeError, "Unable to remove teacher #{mosaic_teacher.id}")

        expect(Teacher.where(id: [ect_manager_teacher.id, mosaic_teacher.id, dfe_teacher.id]).count).to eq 3
      end
    end

    context "when in production" do
      before { allow(Rails.env).to receive(:production?).and_return(true) }

      it "raises and removes nothing" do
        expect { described_class.remove_teachers }
          .to raise_error(RuntimeError, "Cannot clear seed data in production!")

        expect(Teacher.exists?(ect_manager_teacher.id)).to be true
      end
    end
  end
end
