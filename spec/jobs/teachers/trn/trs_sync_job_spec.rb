RSpec.describe Teachers::TRN::TRSSyncJob do
  describe "#perform" do
    subject(:perform) do
      described_class.perform_now(
        teacher:,
        teacher_started_induction_on:,
        teacher_completed_induction_on:,
        outcome:
      )
    end

    let(:teacher) { FactoryBot.create(:teacher) }
    let(:teacher_started_induction_on) { Date.yesterday }
    let(:teacher_completed_induction_on) { nil }
    let(:outcome) { nil }

    before do
      allow(BeginECTInductionJob).to receive(:perform_now)
    end

    it "enqueues a `Teachers::SyncTeacherWithTRSJob` job" do
      freeze_time

      expect { perform }
        .to have_enqueued_job(Teachers::SyncTeacherWithTRSJob)
        .at(5.minutes.from_now)
        .with(teacher:)
    end

    context "when induction has not started" do
      let(:teacher_started_induction_on) { nil }

      it "does not perform begin, pass or fail induction jobs" do
        expect(BeginECTInductionJob).not_to receive(:perform_now)
        expect(PassECTInductionJob).not_to receive(:perform_now)
        expect(FailECTInductionJob).not_to receive(:perform_now)

        perform
      end
    end

    context "when induction has started but has not completed" do
      it "calls a job to begin induction immediately" do
        expect(BeginECTInductionJob).to receive(:perform_now).with(
          trn: teacher.trn,
          start_date: teacher_started_induction_on
        )

        perform
      end

      it "does not perform pass or fail induction job" do
        expect(PassECTInductionJob).not_to receive(:perform_now)
        expect(FailECTInductionJob).not_to receive(:perform_now)

        perform
      end
    end

    context "when induction passed" do
      let(:teacher_completed_induction_on) { Date.current }
      let(:outcome) { "pass" }

      it "performs a pass induction job immediately" do
        expect(PassECTInductionJob).to receive(:perform_now).with(
          trn: teacher.trn,
          start_date: teacher_started_induction_on,
          completed_date: teacher_completed_induction_on
        )

        perform
      end

      it "does not perform begin induction job" do
        expect(BeginECTInductionJob).not_to receive(:perform_now)
        allow(PassECTInductionJob).to receive(:perform_now)

        perform
      end
    end

    context "when induction failed" do
      let(:teacher_completed_induction_on) { Date.current }
      let(:outcome) { "fail" }

      it "performs a fail induction job immediately" do
        expect(FailECTInductionJob).to receive(:perform_now).with(
          trn: teacher.trn,
          start_date: teacher_started_induction_on,
          completed_date: teacher_completed_induction_on
        )

        perform
      end

      it "does not perform begin induction job" do
        expect(BeginECTInductionJob).not_to receive(:perform_now)
        allow(FailECTInductionJob).to receive(:perform_now)

        perform
      end
    end

    context "when the teacher has been released" do
      let(:teacher_completed_induction_on) { Date.current }
      let(:outcome) { nil }

      it "calls a job to begin induction immediately" do
        expect(BeginECTInductionJob).to receive(:perform_now).with(
          trn: teacher.trn,
          start_date: teacher_started_induction_on
        )

        perform
      end

      it "does not perform pass or fail induction job" do
        expect(PassECTInductionJob).not_to receive(:perform_now)
        expect(FailECTInductionJob).not_to receive(:perform_now)

        perform
      end
    end

    context "when the outcome is unknown" do
      let(:teacher_completed_induction_on) { Date.current }
      let(:outcome) { "unknown" }

      it "does not perform begin, pass or fail induction job" do
        expect(BeginECTInductionJob).not_to receive(:perform_now)
        expect(PassECTInductionJob).not_to receive(:perform_now)
        expect(FailECTInductionJob).not_to receive(:perform_now)

        perform
      end
    end
  end
end
