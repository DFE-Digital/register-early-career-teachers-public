RSpec.describe AppropriateBodies::ProcessBatch::RegisterECTJob, type: :job do
  subject(:perform_register_ect_job) do
    described_class.perform_now(pending_induction_submission.id)
  end

  include_context "test TRS API returns a teacher"

  let(:author) do
    FactoryBot.create(
      :appropriate_body_user,
      email: author_email,
      name: author_name,
      dfe_sign_in_organisation_id: appropriate_body_period.dfe_sign_in_organisation_id
    )
  end

  let(:pending_induction_submission_batch) do
    FactoryBot.create(:pending_induction_submission_batch, :claim, appropriate_body_period:)
  end

  let(:pending_induction_submission) do
    FactoryBot.create(:pending_induction_submission,
                      pending_induction_submission_batch:,
                      started_on: 1.week.ago.to_date,
                      training_programme: "provider_led")
  end

  let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
  let(:author_email) { "barry@not-a-clue.co.uk" }
  let(:author_name) { "Barry Cryer" }
  let(:teacher) { Teacher.find_by(trn: pending_induction_submission.trn) }
  let(:induction_period) { teacher.induction_periods.first }

  it "records the teacher" do
    expect {
      perform_register_ect_job
      perform_enqueued_jobs
    }.to change(Teacher, :count).by(1)

    expect(teacher.trn).to eq(pending_induction_submission.trn)
    expect(teacher.trs_first_name).to eq(pending_induction_submission.trs_first_name)
    expect(teacher.trs_last_name).to eq(pending_induction_submission.trs_last_name)
  end

  it "opens an induction", :aggregate_failures do
    expect {
      perform_register_ect_job
      perform_enqueued_jobs
    }.to change(InductionPeriod, :count).by(1)

    expect(teacher.ongoing_induction_period).not_to be_nil
    expect(induction_period.started_on).to eq(pending_induction_submission.started_on)
    expect(induction_period.training_programme).to eq(pending_induction_submission.training_programme)
    expect(induction_period.finished_on).to be_nil
    expect(induction_period.outcome).to be_nil
  end

  it "creates an induction opened event by the author" do
    perform_register_ect_job

    expect(Event.where(event_type: "induction_period_opened").sole).to have_attributes(
      appropriate_body_period_id: appropriate_body_period.id,
      teacher_id: teacher.id,
      induction_period_id: induction_period.id,
      author_email:,
      author_name:
    )
  end

  context "when the teacher was previously registered" do
    before do
      FactoryBot.create(:teacher, trn: pending_induction_submission.trn)
    end

    it "opens a new induction" do
      expect {
        perform_register_ect_job
        perform_enqueued_jobs
      }.to change(InductionPeriod, :count).by(1)
    end

    context "and has an ongoing induction" do
      before do
        FactoryBot.create(:induction_period, :unfinished,
                          teacher: Teacher.find_by(trn: pending_induction_submission.trn))
      end

      it "does not create a concurrent induction" do
        expect {
          perform_register_ect_job
          perform_enqueued_jobs
        }.not_to change(InductionPeriod, :count)
      end
    end
  end
end
