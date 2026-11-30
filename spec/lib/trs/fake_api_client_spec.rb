describe TRS::FakeAPIClient do
  subject(:client) { described_class.new(store:) }

  let(:store) { TRS::FakeTeacherStore.new(redis:) }
  let(:redis) { instance_double(Redis, hgetall: {}) }

  describe "initializing" do
    it "fails when used in production" do
      allow(Rails.env).to receive(:production?).and_return(true)

      expect { client }.to raise_error(TRS::FakeAPIClient::FakeAPIClientUsedInProduction)
    end
  end

  describe "#find_teacher" do
    let(:trs_teacher) { client.find_teacher(trn:) }

    context "without a special TRN" do
      let(:trn) { 1_234_567 }

      it "returns a teacher" do
        expect(trs_teacher).to be_a(TRS::Teacher)
      end

      it "has a first name" do
        expect(trs_teacher.trs_first_name).to be_present
      end

      it "has a last name" do
        expect(trs_teacher.trs_last_name).to be_present
      end

      it "returns a teacher with a qts_awarded_on date" do
        expect(trs_teacher.trs_qts_awarded_on).not_to be_nil
      end

      it "returns a teacher who is not prohibited from teaching" do
        expect(trs_teacher).not_to be_prohibited_from_teaching
      end
    end

    context "with options stored for an ordinary TRN" do
      let(:trn) { 1_234_567 }
      let(:stored_options) { {} }

      before do
        allow(redis).to receive(:hgetall)
          .with("trs:options:#{trn}")
          .and_return(stored_options)
      end

      context "without QTS" do
        let(:stored_options) { { "has_qts" => "false" } }

        it "returns a teacher without QTS" do
          expect(trs_teacher).to be_no_qts
        end
      end

      context "when prohibited from teaching" do
        let(:stored_options) { { "prohibited_from_teaching" => "true" } }

        it "returns a prohibited teacher" do
          expect(trs_teacher).to be_prohibited_from_teaching
        end
      end

      context "with an induction status override" do
        let(:stored_options) { { "induction_status" => "Exempt" } }

        it "uses the configured induction status" do
          expect(trs_teacher.trs_induction_status).to eq("Exempt")
        end
      end

      context "when configured as not found" do
        let(:stored_options) { { "error_type" => "not_found" } }

        it "raises TeacherNotFound" do
          expect { trs_teacher }.to raise_error(TRS::Errors::TeacherNotFound)
        end
      end

      context "when configured as deactivated" do
        let(:stored_options) { { "error_type" => "deactivated" } }

        it "raises TeacherDeactivated" do
          expect { trs_teacher }.to raise_error(TRS::Errors::TeacherDeactivated)
        end
      end

      context "when configured as merged" do
        let(:stored_options) { { "error_type" => "merged" } }

        it "raises TeacherMerged" do
          expect { trs_teacher }.to raise_error(TRS::Errors::TeacherMerged)
        end
      end

      context "when induction info is also present for the TRN" do
        let(:stored_options) { { "induction_status" => "InProgress" } }
        let(:stored_induction) do
          {
            "status" => "Passed",
            "startDate" => 3.years.ago.to_date.to_s,
            "completedDate" => 1.month.ago.to_date.to_s,
            "modifiedOn" => 1.week.ago.to_date.to_s
          }
        end

        before do
          allow(redis).to receive(:hgetall)
            .with("trs:induction:#{trn}")
            .and_return(stored_induction)
        end

        it "is used in preference to the stored options" do
          expect(trs_teacher.trs_induction_status).to eq "Passed"
        end
      end
    end

    it "does not carry options between lookups on the same client" do
      prohibited_teacher = client.find_teacher(trn: "7000003")
      ordinary_teacher = client.find_teacher(trn: "1234567")

      expect(prohibited_teacher).to be_prohibited_from_teaching
      expect(ordinary_teacher).not_to be_prohibited_from_teaching
    end

    context "with TRN is 7_000_001" do
      let(:trn) { 7_000_001 }

      it "returns a teacher who is not QTS awarded" do
        expect(trs_teacher).to be_no_qts
      end

      it "returns a teacher without a qts_awarded_on date" do
        expect(trs_teacher.trs_qts_awarded_on).to be_nil
      end
    end

    context "when TRN is 7_000_002" do
      let(:trn) { 7_000_002 }

      it do
        expect { trs_teacher }.to raise_error(TRS::Errors::TeacherNotFound)
      end
    end

    context "when TRN is 7_000_003" do
      let(:trn) { 7_000_003 }

      it "returns a teacher with a prohibited from teaching alert" do
        expect(trs_teacher).to be_prohibited_from_teaching
      end
    end

    context "when TRN is 7_000_004" do
      let(:trn) { 7_000_004 }

      it do
        expect { trs_teacher }.to raise_error(TRS::Errors::TeacherDeactivated)
      end
    end

    context "when TRN is 7_000_005" do
      let(:trn) { 7_000_005 }

      it "returns a teacher who has alerts" do
        expect(trs_teacher).to have_alerts
      end

      it "returns a teacher who is not prohibited from teaching" do
        expect(trs_teacher).not_to be_prohibited_from_teaching
      end
    end

    context "when TRN is 7_000_006" do
      let(:trn) { 7_000_006 }

      it "returns a teacher (this teacher should be seeded with early_roll_out_mentor_attrs, see db/seeds/teachers.rb)" do
        expect(trs_teacher).to be_present
      end
    end

    context "when TRN is 7_000_007" do
      let(:trn) { 7_000_007 }

      it "returns a teacher who has passed" do
        expect(trs_teacher.trs_induction_status).to eql("Passed")
      end
    end

    context "when TRN is 7_000_008" do
      let(:trn) { 7_000_008 }

      it "returns a teacher who has failed" do
        expect(trs_teacher.trs_induction_status).to eql("Failed")
      end
    end

    context "when TRN is 7_000_009" do
      let(:trn) { 7_000_009 }

      it "returns a teacher who is exempt" do
        expect(trs_teacher.trs_induction_status).to eql("Exempt")
      end
    end

    context "when the teacher already exists in the database" do
      let(:trn) { 1_112_222 }

      before do
        FactoryBot.create(:teacher, trn:, trs_first_name: "Christopher", trs_last_name: "Eccleston")
      end

      it "returns the TRS teacher with name of the existing teacher" do
        expect(trs_teacher.trs_first_name).to eql("Christopher")
        expect(trs_teacher.trs_last_name).to eql("Eccleston")
      end
    end
  end

  describe "Redis data storing functionality", :redis do
    let(:teacher) { FactoryBot.build(:teacher) }
    let(:trn) { teacher.trn }
    let(:key) { "trs:induction:#{trn}" }
    let(:start_date) { 3.months.ago.to_date }

    let(:redis) do
      Redis.new(
        url: ENV.fetch("REDIS_CACHE_URL", "redis://localhost:6379")
      )
    end

    let(:redis_client) { redis }
    let(:trs_teacher) { client.find_teacher(trn:) }

    before { store.clear(trn) }
    after { store.clear(trn) }

    describe "#begin_induction!" do
      before { client.begin_induction!(trn: teacher.trn, start_date:) }

      it "writes the in progress status to Redis" do
        expect(redis_client.hgetall(key)).to match(
          include(
            "status" => "InProgress",
            "startDate" => start_date.to_s
          )
        )
      end

      it "retrieves the teacher record with the updated info" do
        expect(trs_teacher.trs_induction_status).to eql("InProgress")
      end
    end

    describe "#pass_induction!" do
      let(:completed_date) { 1.day.ago.to_date }

      before { subject.pass_induction!(trn: teacher.trn, start_date:, completed_date:) }

      it "writes the passed status to Redis" do
        expect(redis_client.hgetall(key)).to match(
          include(
            "status" => "Passed",
            "startDate" => start_date.to_s,
            "completedDate" => completed_date.to_s
          )
        )
      end

      it "retrieves the teacher record with the updated info" do
        expect(trs_teacher.trs_induction_status).to eql("Passed")
      end
    end

    describe "#fail_induction!" do
      let(:completed_date) { 1.day.ago.to_date }

      before { subject.fail_induction!(trn: teacher.trn, start_date:, completed_date:) }

      it "writes the failed status to Redis" do
        expect(redis_client.hgetall(key)).to match(
          include(
            "status" => "Failed",
            "startDate" => start_date.to_s,
            "completedDate" => completed_date.to_s
          )
        )
      end

      it "retrieves the teacher record with the updated info" do
        expect(trs_teacher.trs_induction_status).to eql("Failed")
      end
    end

    describe "#reset_teacher_induction!" do
      let(:completed_date) { 1.day.ago.to_date }

      before { subject.reset_teacher_induction!(trn: teacher.trn) }

      it "clears the start date and completed date in Redis, and sets status back to required to complete" do
        expect(redis_client.hgetall(key)).to match(
          include(
            "status" => "RequiredToComplete",
            "startDate" => "",
            "completedDate" => ""
          )
        )
      end

      it "retrieves the teacher record with the updated info" do
        expect(trs_teacher.trs_induction_status).to eql("RequiredToComplete")
      end
    end

    describe "#reopen_teacher_induction!" do
      let(:completed_date) { 1.day.ago.to_date }

      before { subject.reopen_teacher_induction!(trn: teacher.trn, start_date:) }

      it "sets the status to InProgress, sets the startDate to the provided one and clears the completedDate" do
        expect(redis_client.hgetall(key)).to match(
          include(
            "status" => "InProgress",
            "startDate" => start_date.to_s,
            "completedDate" => ""
          )
        )
      end

      it "retrieves the teacher record with the updated info" do
        expect(trs_teacher.trs_induction_status).to eql("InProgress")
      end
    end
  end
end
