describe ECTAtSchoolPeriod do
  describe "declarative updates" do
    describe "school target" do
      let(:instance) { FactoryBot.create(:ect_at_school_period, :unfinished, school: target) }
      let!(:target) { FactoryBot.create(:school) }

      it_behaves_like "a declarative metadata model", on_event: %i[create destroy update]

      describe "previous school target" do
        def will_change_attribute(attribute_to_change:, new_value:)
          DeclarativeUpdates.skip(:metadata) { FactoryBot.create(:school, id: new_value) } if attribute_to_change == :school_id
        end

        it_behaves_like "a declarative metadata model", on_event: %i[update], when_changing: %i[school_id], target_optional: false
      end
    end

    describe "teacher target" do
      let(:instance) { FactoryBot.create(:ect_at_school_period, :unfinished, teacher: target) }
      let!(:target) { FactoryBot.create(:teacher) }

      it_behaves_like "a declarative metadata model", on_event: %i[create destroy update]
    end
  end

  describe "associations" do
    it { is_expected.to belong_to(:school).inverse_of(:ect_at_school_periods) }
    it { is_expected.to belong_to(:teacher).inverse_of(:ect_at_school_periods) }
    it { is_expected.to belong_to(:school_reported_appropriate_body).class_name("AppropriateBodyPeriod").optional }
    it { is_expected.to belong_to(:reported_leaving_by_school).class_name("School").optional }
    it { is_expected.to have_many(:mentorship_periods).inverse_of(:mentee) }
    it { is_expected.to have_many(:training_periods) }
    it { is_expected.to have_many(:mentors).through(:mentorship_periods).source(:mentor) }
    it { is_expected.to have_many(:events) }

    describe ".current_or_next_training_period" do
      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, started_on: 1.year.ago) }

      it { is_expected.to have_one(:current_or_next_training_period).class_name("TrainingPeriod") }

      context "when there is a current period" do
        let!(:training_period) { FactoryBot.create(:training_period, :unfinished, ect_at_school_period:) }

        it "returns the current training_period" do
          expect(ect_at_school_period.current_or_next_training_period).to eql(training_period)
        end
      end

      context "when there is a current period and a future period" do
        let!(:training_period) { FactoryBot.create(:training_period, started_on: 1.year.ago, finished_on: 2.weeks.from_now, ect_at_school_period:) }
        let!(:future_training_period) { FactoryBot.create(:training_period, started_on: 2.weeks.from_now.next_day, finished_on: nil, ect_at_school_period:) }

        it "returns the current ect_at_school_period" do
          expect(ect_at_school_period.current_or_next_training_period).to eql(training_period)
        end
      end

      context "when there is no current period" do
        let!(:training_period) { FactoryBot.create(:training_period, :finished, ect_at_school_period:) }

        it "returns nil" do
          expect(ect_at_school_period.current_or_next_training_period).to be_nil
        end
      end
    end

    describe "#current_or_next_or_latest_training_period" do
      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, started_on: 1.year.ago) }

      context "when there is a current period and a future period" do
        let!(:current_training_period) do
          FactoryBot.create(
            :training_period,
            :provider_led,
            ect_at_school_period:,
            started_on: Date.current,
            finished_on: Date.current.next_month
          )
        end
        let!(:future_training_period) do
          FactoryBot.create(
            :training_period,
            :unfinished,
            :provider_led,
            ect_at_school_period:,
            started_on: current_training_period.finished_on.next_day
          )
        end

        it "returns the current period" do
          expect(ect_at_school_period.current_or_next_or_latest_training_period).to eq(current_training_period)
        end
      end

      context "when there is a next period and a later future period" do
        let!(:next_training_period) do
          FactoryBot.create(
            :training_period,
            :provider_led,
            ect_at_school_period:,
            started_on: Date.tomorrow,
            finished_on: Date.current.next_month
          )
        end
        let!(:future_training_period) do
          FactoryBot.create(
            :training_period,
            :unfinished,
            :provider_led,
            ect_at_school_period:,
            started_on: next_training_period.finished_on.next_day
          )
        end

        it "returns the next period" do
          expect(ect_at_school_period.current_or_next_or_latest_training_period).to eq(next_training_period)
        end
      end

      context "when there is no current or future period" do
        let!(:latest_training_period) do
          FactoryBot.create(
            :training_period,
            :finished,
            :provider_led,
            ect_at_school_period:,
            started_on: 1.year.ago,
            finished_on: 1.month.ago
          )
        end

        it "returns the latest period" do
          expect(ect_at_school_period.current_or_next_or_latest_training_period).to eq(latest_training_period)
        end
      end
    end

    describe "#provider_led_training_paused?" do
      subject { ect_at_school_period }

      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, started_on: 1.year.ago) }
      let(:finished_on) { 1.month.ago.to_date }
      let(:finished_training_period_attributes) { { ect_at_school_period:, started_on: 1.year.ago, finished_on: } }

      context "when the latest training period is provider-led and withdrawn" do
        before do
          FactoryBot.create(:training_period, :provider_led, **finished_training_period_attributes, withdrawn_at: finished_on, withdrawal_reason: "other")
        end

        it { is_expected.to be_provider_led_training_paused }

        context "when the training period was withdrawn today" do
          let(:finished_on) { Date.current }

          it { is_expected.to be_provider_led_training_paused }
        end

        context "when there is a later current training period" do
          before do
            FactoryBot.create(:training_period, :provider_led, :unfinished, ect_at_school_period:, started_on: 1.week.ago)
          end

          it { is_expected.not_to be_provider_led_training_paused }
        end
      end

      context "when the latest training period is provider-led and deferred" do
        before do
          FactoryBot.create(:training_period, :provider_led, **finished_training_period_attributes, deferred_at: finished_on, deferral_reason: "parental_leave")
        end

        it { is_expected.to be_provider_led_training_paused }
      end

      context "when the latest training period is provider-led and finished without being withdrawn or deferred" do
        before { FactoryBot.create(:training_period, :provider_led, **finished_training_period_attributes) }

        it { is_expected.not_to be_provider_led_training_paused }
      end

      context "when the latest training period is school-led" do
        before { FactoryBot.create(:training_period, :school_led, **finished_training_period_attributes) }

        it { is_expected.not_to be_provider_led_training_paused }
      end

      context "when there are no training periods" do
        it { is_expected.not_to be_provider_led_training_paused }
      end
    end

    describe "#provider_led_training_active_or_paused?" do
      subject { ect_at_school_period }

      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, started_on: 1.year.ago) }

      context "when the current training period is provider-led" do
        before { FactoryBot.create(:training_period, :provider_led, :unfinished, ect_at_school_period:, started_on: 1.year.ago) }

        it { is_expected.to be_provider_led_training_active_or_paused }
      end

      context "when the latest training period is provider-led and withdrawn" do
        before do
          FactoryBot.create(:training_period, :provider_led, ect_at_school_period:, started_on: 1.year.ago, finished_on: 1.month.ago, withdrawn_at: 1.month.ago, withdrawal_reason: "other")
        end

        it { is_expected.to be_provider_led_training_active_or_paused }
      end

      context "when the current training period is school-led" do
        before { FactoryBot.create(:training_period, :school_led, :unfinished, ect_at_school_period:, started_on: 1.year.ago) }

        it { is_expected.not_to be_provider_led_training_active_or_paused }
      end

      context "when there are no training periods" do
        it { is_expected.not_to be_provider_led_training_active_or_paused }
      end
    end

    describe "leaving/joining training periods" do
      let(:ect_at_school_period) do
        FactoryBot.create(
          :ect_at_school_period,
          :unfinished,
          started_on: 2.years.ago
        )
      end
      let!(:most_recent_training_period) do
        FactoryBot.create(
          :training_period,
          :for_ect,
          started_on: 1.year.ago,
          finished_on: 2.weeks.from_now,
          ect_at_school_period:
        )
      end
      let!(:oldest_training_period) do
        FactoryBot.create(
          :training_period,
          :for_ect,
          started_on: 2.years.ago,
          finished_on: 1.year.ago - 1.day,
          ect_at_school_period:
        )
      end

      describe "#earliest_training_period" do
        subject(:earliest_training_period) do
          ect_at_school_period.earliest_training_period
        end

        it { is_expected.to eql(oldest_training_period) }
      end

      describe "#latest_training_period" do
        subject(:latest_training_period) do
          ect_at_school_period.latest_training_period
        end

        it { is_expected.to eql(most_recent_training_period) }
      end
    end

    describe ".upcoming_mentorship_periods" do
      subject(:upcoming_mentorship_periods) do
        ect_at_school_period.upcoming_mentorship_periods
      end

      let(:ect_at_school_period) do
        FactoryBot.create(
          :ect_at_school_period,
          :unfinished,
          started_on: 2.years.ago
        )
      end
      let(:mentor_at_school_period) do
        FactoryBot.create(
          :mentor_at_school_period,
          :unfinished,
          school: ect_at_school_period.school,
          started_on: 3.years.ago
        )
      end

      let!(:finished_mentorship_period) do
        FactoryBot.create(
          :mentorship_period,
          mentee: ect_at_school_period,
          mentor: mentor_at_school_period,
          started_on: 2.years.ago,
          finished_on: 9.months.ago
        )
      end
      let!(:current_mentorship_period) do
        FactoryBot.create(
          :mentorship_period,
          mentee: ect_at_school_period,
          mentor: mentor_at_school_period,
          started_on: finished_mentorship_period.finished_on.next_day,
          finished_on: 2.weeks.from_now
        )
      end
      let!(:upcoming_mentorship_period) do
        FactoryBot.create(
          :mentorship_period,
          mentee: ect_at_school_period,
          mentor: mentor_at_school_period,
          started_on: current_mentorship_period.finished_on.next_day,
          finished_on: current_mentorship_period.finished_on.next_day + 6.months
        )
      end
      let!(:another_upcoming_mentorship_period) do
        FactoryBot.create(
          :mentorship_period,
          :unfinished,
          mentee: ect_at_school_period,
          mentor: mentor_at_school_period,
          started_on: upcoming_mentorship_period.finished_on.next_day
        )
      end

      it { is_expected.to contain_exactly(upcoming_mentorship_period, another_upcoming_mentorship_period) }
    end

    describe ".current_or_next_mentorship_period" do
      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, started_on: 1.year.ago, finished_on: nil) }
      let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, :unfinished, school: ect_at_school_period.school) }
      let(:mentorship_started_on) { 3.weeks.ago }
      let(:mentorship_finished_on) { nil }

      let!(:mentorship_period) do
        FactoryBot.create(
          :mentorship_period,
          mentee: ect_at_school_period,
          mentor: mentor_at_school_period,
          started_on: mentorship_started_on,
          finished_on: mentorship_finished_on
        )
      end

      it { is_expected.to have_one(:current_or_next_mentorship_period).class_name("MentorshipPeriod") }

      context "when there is a current period" do
        it "returns the current mentorship_period" do
          expect(ect_at_school_period.current_or_next_mentorship_period).to eql(mentorship_period)
        end
      end

      context "when there is a current period and a future period" do
        let(:mentorship_finished_on) { 1.week.from_now }

        let!(:future_mentorship_period) do
          FactoryBot.create(
            :mentorship_period,
            :unfinished,
            mentee: ect_at_school_period,
            mentor: mentor_at_school_period,
            started_on: mentorship_finished_on + 1.day,
            finished_on: nil
          )
        end

        it "returns the current mentorship_period" do
          expect(ect_at_school_period.current_or_next_mentorship_period).to eql(mentorship_period)
        end
      end

      context "when there is no current period" do
        let(:mentorship_finished_on) { 1.week.ago }

        it "returns nil" do
          expect(ect_at_school_period.current_or_next_mentorship_period).to be_nil
        end
      end
    end

    describe ".latest_mentorship_period" do
      subject { ect_at_school_period.latest_mentorship_period }

      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, started_on: 1.year.ago) }
      let(:mentor_at_school_period) { FactoryBot.create(:mentor_at_school_period, :unfinished, school: ect_at_school_period.school) }
      let(:mentorship_started_on) { 3.weeks.ago }
      let(:mentorship_finished_on) { nil }
      let!(:latest_mentorship_period) do
        FactoryBot.create(
          :mentorship_period,
          mentee: ect_at_school_period,
          mentor: mentor_at_school_period,
          started_on: mentorship_started_on,
          finished_on: mentorship_finished_on
        )
      end

      before do
        # Previous mentorship period.
        FactoryBot.create(
          :mentorship_period,
          mentee: ect_at_school_period,
          mentor: mentor_at_school_period,
          started_on: latest_mentorship_period.started_on - 6.months,
          finished_on: latest_mentorship_period.started_on - 1.day
        )
      end

      it { is_expected.to eq(latest_mentorship_period) }
    end
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:started_on) }
    it { is_expected.to validate_presence_of(:school_id) }
    it { is_expected.to validate_presence_of(:teacher_id) }

    context "school_reported_appropriate_body_id on :register_ect" do
      context ":register_ect context" do
        it { is_expected.to validate_presence_of(:school_reported_appropriate_body_id).on(:register_ect) }

        context "when the school is independent" do
          context "when national ab chosen" do
            subject { FactoryBot.build_stubbed(:ect_at_school_period, :independent_school, :national_ab) }

            it { is_expected.to be_valid(:register_ect) }
          end

          context "when teaching school hub ab chosen" do
            subject { FactoryBot.build_stubbed(:ect_at_school_period, :independent_school, :teaching_school_hub_ab) }

            it { is_expected.to be_valid(:register_ect) }
          end

          context "when local authority ab chosen" do
            subject { FactoryBot.build_stubbed(:ect_at_school_period, :independent_school, :local_authority_ab) }

            it { is_expected.to have_error(:school_reported_appropriate_body_id, "Must be national or teaching school hub", :register_ect) }
          end
        end

        context "when the school is state_funded" do
          subject { FactoryBot.build(:ect_at_school_period, :state_funded_school) }

          context "when national ab chosen" do
            subject { FactoryBot.build(:ect_at_school_period, :state_funded_school, :national_ab) }

            it { is_expected.to have_error(:school_reported_appropriate_body_id, "Must be teaching school hub", :register_ect) }
          end

          context "when teaching school hub ab chosen" do
            subject { FactoryBot.create(:ect_at_school_period, :state_funded_school, :teaching_school_hub_ab) }

            it { is_expected.to be_valid(:register_ect) }
          end

          context "when local authority ab chosen" do
            subject { FactoryBot.build(:ect_at_school_period, :state_funded_school, :local_authority_ab) }

            it { is_expected.to have_error(:school_reported_appropriate_body_id, "Must be teaching school hub", :register_ect) }
          end
        end
      end

      context "no context" do
        context "when the school is independent" do
          context "when national ab chosen" do
            subject { FactoryBot.create(:ect_at_school_period, :independent_school, :national_ab) }

            it { is_expected.to be_valid }
          end

          context "when teaching school hub ab chosen" do
            subject { FactoryBot.create(:ect_at_school_period, :independent_school, :teaching_school_hub_ab) }

            it { is_expected.to be_valid }
          end

          context "when local authority ab chosen" do
            subject { FactoryBot.create(:ect_at_school_period, :independent_school, :local_authority_ab) }

            it { is_expected.to be_valid }
          end
        end

        context "when the school is state_funded" do
          subject { FactoryBot.build(:ect_at_school_period, :state_funded_school) }

          context "when national ab chosen" do
            subject { FactoryBot.create(:ect_at_school_period, :state_funded_school, :national_ab) }

            it { is_expected.to be_valid }
          end

          context "when teaching school hub ab chosen" do
            subject { FactoryBot.create(:ect_at_school_period, :state_funded_school, :teaching_school_hub_ab) }

            it { is_expected.to be_valid }
          end

          context "when local authority ab chosen" do
            subject { FactoryBot.create(:ect_at_school_period, :state_funded_school, :local_authority_ab) }

            it { is_expected.to be_valid }
          end
        end
      end
    end

    context "when updating the school-reported appropriate body" do
      let(:national_body_period) { FactoryBot.create(:appropriate_body_period, :national) }

      context "when the school is state-funded" do
        let(:body_type_error) { "Must be teaching school hub" }

        context "when the period ends today" do
          let!(:ect_at_school_period) do
            FactoryBot.create(:ect_at_school_period, :state_funded_school, :unfinished, finished_on: Date.current)
          end
          let(:teaching_school_hub_period) { FactoryBot.create(:appropriate_body_period, :teaching_school_hub) }

          it "rejects assigning a teaching school hub that has changed to national" do
            teaching_school_hub_period.update!(
              body_type: :national,
              national_body: FactoryBot.create(:national_body),
              teaching_school_hub: nil,
              provisioning_school: nil
            )

            ect_at_school_period.assign_attributes(school_reported_appropriate_body_id: teaching_school_hub_period.id)

            expect(ect_at_school_period).to have_error(:school_reported_appropriate_body_id, body_type_error)
          end
        end

        context "when the period starts in the future" do
          subject(:ect_at_school_period) do
            FactoryBot.create(:ect_at_school_period, :state_funded_school, :not_started_yet, finished_on: 1.month.from_now.to_date)
          end

          before { ect_at_school_period.assign_attributes(school_reported_appropriate_body: national_body_period) }

          it { is_expected.to have_error(:school_reported_appropriate_body_id, body_type_error) }
        end

        context "when the period has ended" do
          let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :state_funded_school, :finished) }

          it "allows changing the reported body to national" do
            expect(ect_at_school_period.update(school_reported_appropriate_body: national_body_period)).to be(true)
          end
        end

        context "when the period already records a national body" do
          let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :state_funded_school, :unfinished, :national_ab) }

          it "allows an unrelated update" do
            expect(ect_at_school_period.update(email: "updated@example.com")).to be(true)
          end
        end
      end

      context "when the school is independent" do
        let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :independent_school, :unfinished, :teaching_school_hub_ab) }

        it "allows changing the reported body to national" do
          expect(ect_at_school_period.update(school_reported_appropriate_body: national_body_period)).to be(true)
        end
      end
    end

    context "email" do
      it { is_expected.to allow_value(nil).for(:email) }
      it { is_expected.to allow_value("test@example.com").for(:email) }
      it { is_expected.not_to allow_value("invalid_email").for(:email) }
    end

    describe "overlapping periods" do
      let(:started_on_message) { "Start date cannot overlap another Teacher ECT period" }
      let(:finished_on_message) { "End date cannot overlap another Teacher ECT period" }
      let(:teacher) { FactoryBot.create(:teacher) }

      describe "#teacher_distinct_period" do
        PeriodHelpers::PeriodExamples.period_examples.each_with_index do |test, index|
          context test.description do
            before do
              FactoryBot.create(:ect_at_school_period, teacher:,
                                                       started_on: test.existing_period_range.first,
                                                       finished_on: test.existing_period_range.last)
              period.valid?
            end

            let(:period) do
              FactoryBot.build(:ect_at_school_period, teacher:,
                                                      started_on: test.new_period_range.first,
                                                      finished_on: test.new_period_range.last)
            end

            let(:messages) { period.errors.messages }

            it "is #{test.expected_valid ? 'valid' : 'invalid'}" do
              if test.expected_valid
                expect(messages).not_to have_key(:started_on)
                expect(messages).not_to have_key(:finished_on)
              else
                case index
                when 0
                  expect(messages[:started_on]).to include(started_on_message)
                  expect(messages).not_to have_key(:finished_on)
                when 1
                  expect(messages[:started_on]).to include(started_on_message)
                  expect(messages).not_to have_key(:finished_on)
                when 2
                  expect(messages).not_to have_key(:started_on)
                  expect(messages[:finished_on]).to include(finished_on_message)
                end
              end
            end
          end
        end
      end
    end

    describe "concurrent ongoing periods" do
      subject(:save_concurrent_ongoing_period!) do
        concurrent_ongoing_period.save!
      end

      before { freeze_time }

      let(:teacher) { FactoryBot.create(:teacher) }
      let(:school) { FactoryBot.create(:school) }

      let!(:ongoing_ect_at_school_period) do
        FactoryBot.create(
          :ect_at_school_period,
          :unfinished,
          teacher:,
          school:,
          started_on: 1.year.ago
        )
      end

      context "at different schools" do
        let(:other_school) { FactoryBot.create(:school) }
        let(:concurrent_ongoing_period) do
          FactoryBot.build(
            :ect_at_school_period,
            :unfinished,
            teacher:,
            school: other_school,
            started_on: 1.week.from_now
          )
        end

        it do
          expect { save_concurrent_ongoing_period! }
            .to raise_error(ActiveRecord::RecordInvalid)
        end
      end

      context "at the same school" do
        let(:concurrent_ongoing_period) do
          FactoryBot.build(
            :ect_at_school_period,
            :unfinished,
            teacher:,
            school:,
            started_on: 1.week.from_now
          )
        end

        it do
          expect { save_concurrent_ongoing_period! }
            .to raise_error(ActiveRecord::RecordInvalid)
        end
      end
    end
  end

  describe "check constraints" do
    subject { FactoryBot.build(:ect_at_school_period, school:, teacher:, started_on: Date.current, finished_on: Date.yesterday) }

    let(:school) { FactoryBot.create(:school) }
    let(:teacher) { FactoryBot.create(:teacher) }

    it "prevents periods with a duration less than 1 day from being written to the database" do
      expect { subject.save(validate: false) }.to raise_error(ActiveRecord::StatementInvalid, /PG::DataException/)
    end
  end

  describe "scopes" do
    let!(:teacher) { FactoryBot.create(:teacher) }
    let!(:school) { period_1.school }
    let!(:period_1) { FactoryBot.create(:ect_at_school_period, :state_funded_school, teacher:, started_on: "2023-01-01", finished_on: "2023-06-01") }
    let!(:period_2) { FactoryBot.create(:ect_at_school_period, :state_funded_school, teacher:, started_on: "2023-06-02", finished_on: "2023-12-11") }
    let!(:period_3) { FactoryBot.create(:ect_at_school_period, :teaching_school_hub_ab, teacher:, school:, started_on: "2023-12-12", finished_on: nil) }

    describe ".for_school" do
      let!(:teacher_2_period) { FactoryBot.create(:ect_at_school_period, :teaching_school_hub_ab, school:, started_on: "2023-02-01", finished_on: "2023-07-01") }

      it "returns only ect periods for the specified school" do
        expect(described_class.for_school(period_1.school_id)).to match_array([period_1, period_3, teacher_2_period])
      end
    end

    describe ".for_teacher" do
      it "returns ect periods only for the specified teacher" do
        expect(described_class.for_teacher(teacher.id)).to match_array([period_1, period_2, period_3])
      end
    end

    describe ".with_partnerships_for_contract_period" do
      let!(:training_period) do
        FactoryBot.create(:training_period, :for_ect, ect_at_school_period: period_2,
                                                      started_on: period_2.started_on,
                                                      finished_on: period_2.finished_on)
      end

      it "returns ect in training periods only for the specified contract period" do
        expect(described_class.with_partnerships_for_contract_period(training_period.school_partnership.contract_period.id)).to match_array([period_2])
      end
    end

    describe ".with_expressions_of_interest_for_contract_period" do
      let!(:training_period) do
        FactoryBot.create(:training_period,
                          :with_only_expression_of_interest,
                          :for_ect,
                          ect_at_school_period: period_2,
                          started_on: period_2.started_on,
                          finished_on: period_2.finished_on)
      end

      it "returns ect in training periods only for the specified contract period" do
        expect(described_class.with_expressions_of_interest_for_contract_period(training_period.expression_of_interest.contract_period.id)).to match_array([period_2])
      end
    end

    describe ".with_expressions_of_interest_for_lead_provider_and_contract_period" do
      let!(:training_period) do
        FactoryBot.create(:training_period,
                          :with_only_expression_of_interest,
                          :for_ect,
                          ect_at_school_period: period_2,
                          started_on: period_2.started_on,
                          finished_on: period_2.finished_on)
      end

      it "returns ect in training periods only for the specified contract period and lead provider" do
        expect(described_class.with_expressions_of_interest_for_lead_provider_and_contract_period(training_period.expression_of_interest.contract_period.id, training_period.expression_of_interest.lead_provider_id)).to match_array([period_2])
      end
    end

    describe ".unclaimed_by_school_reported_appropriate_body" do
      let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period, :teaching_school_hub) }
      let(:other_appropriate_body) { FactoryBot.create(:appropriate_body_period, :teaching_school_hub) }

      let!(:period_without_induction_period) { FactoryBot.create(:ect_at_school_period, :unfinished, school_reported_appropriate_body: appropriate_body_period) }
      let!(:period_with_ongoing_induction_period_for_same_appropriate_body) { FactoryBot.create(:ect_at_school_period, :unfinished, school_reported_appropriate_body: appropriate_body_period) }
      let!(:period_claimed_by_same_appropriate_body_before_placement) { FactoryBot.create(:ect_at_school_period, :unfinished, school_reported_appropriate_body: appropriate_body_period) }
      let!(:period_with_ongoing_induction_period_for_different_appropriate_body) { FactoryBot.create(:ect_at_school_period, :unfinished, school_reported_appropriate_body: appropriate_body_period) }
      let!(:period_claimed_by_different_appropriate_body_during_placement) { FactoryBot.create(:ect_at_school_period, :unfinished, school_reported_appropriate_body: appropriate_body_period) }
      let!(:period_with_finished_induction_period) { FactoryBot.create(:ect_at_school_period, :unfinished, school_reported_appropriate_body: appropriate_body_period) }
      let!(:finished_period) { FactoryBot.create(:ect_at_school_period, :finished, school_reported_appropriate_body: appropriate_body_period) }
      let!(:period_with_different_appropriate_body) { FactoryBot.create(:ect_at_school_period, :unfinished, school_reported_appropriate_body: other_appropriate_body) }

      before do
        FactoryBot.create(:induction_period, :unfinished, appropriate_body_period:, teacher: period_with_ongoing_induction_period_for_same_appropriate_body.teacher)
        FactoryBot.create(:induction_period, :unfinished, appropriate_body_period:, teacher: period_claimed_by_same_appropriate_body_before_placement.teacher, started_on: 2.years.ago)
        FactoryBot.create(:induction_period, :unfinished, appropriate_body_period: other_appropriate_body, teacher: period_with_ongoing_induction_period_for_different_appropriate_body.teacher, started_on: 2.years.ago)
        FactoryBot.create(:induction_period, :unfinished, appropriate_body_period: other_appropriate_body, teacher: period_claimed_by_different_appropriate_body_during_placement.teacher, started_on: 6.months.ago)
        FactoryBot.create(:induction_period, started_on: 1.year.ago, finished_on: 1.month.ago, teacher: period_with_finished_induction_period.teacher)
      end

      it "returns only current/future periods not claimed by their school_reported_appropriate_body" do
        results = described_class.unclaimed_by_school_reported_appropriate_body

        expect(results).to include(
          period_without_induction_period,
          period_with_finished_induction_period,
          period_with_ongoing_induction_period_for_different_appropriate_body,
          period_with_different_appropriate_body
        )
        expect(results).not_to include(
          period_with_ongoing_induction_period_for_same_appropriate_body,
          period_claimed_by_same_appropriate_body_before_placement,
          period_claimed_by_different_appropriate_body_during_placement,
          finished_period
        )
      end

      it "excludes the same periods as ECTAtSchoolPeriods::AppropriateBody using its date range rule" do
        current_periods = described_class.current_or_future
        without_induction_period_started_during_placement = current_periods.reject { ECTAtSchoolPeriods::AppropriateBody.new(it).from_induction? }

        expect(current_periods.without_ongoing_induction_period_started_during_placement)
          .to match_array(without_induction_period_started_during_placement)
      end
    end

    describe ".claimed_by_school_reported_appropriate_body" do
      subject(:results) { described_class.claimed_by_school_reported_appropriate_body }

      let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period, :teaching_school_hub) }
      let(:other_appropriate_body_period) { FactoryBot.create(:appropriate_body_period, :teaching_school_hub) }
      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :unfinished, school_reported_appropriate_body: appropriate_body_period) }

      context "when there is no induction period" do
        it "excludes the period" do
          expect(results).not_to include(ect_at_school_period)
        end
      end

      context "when the school-reported appropriate body's induction period is not ongoing" do
        before { FactoryBot.create(:induction_period, appropriate_body_period:, teacher: ect_at_school_period.teacher, started_on: 6.months.ago, finished_on: 1.month.ago) }

        it "excludes the period" do
          expect(results).not_to include(ect_at_school_period)
        end
      end

      context "when the school-reported appropriate body claimed the ECT before the placement" do
        before { FactoryBot.create(:induction_period, :unfinished, appropriate_body_period:, teacher: ect_at_school_period.teacher, started_on: 2.years.ago) }

        it "includes the period" do
          expect(results).to include(ect_at_school_period)
        end
      end

      context "when the school-reported appropriate body claimed the ECT during the placement" do
        before { FactoryBot.create(:induction_period, :unfinished, appropriate_body_period:, teacher: ect_at_school_period.teacher, started_on: 6.months.ago) }

        it "includes the period" do
          expect(results).to include(ect_at_school_period)
        end
      end

      context "when another appropriate body claimed the ECT during the placement" do
        before { FactoryBot.create(:induction_period, :unfinished, appropriate_body_period: other_appropriate_body_period, teacher: ect_at_school_period.teacher, started_on: 6.months.ago) }

        it "excludes the period" do
          expect(results).not_to include(ect_at_school_period)
        end
      end
    end

    describe ".without_ongoing_induction_period_started_during_placement" do
      subject(:results) { described_class.without_ongoing_induction_period_started_during_placement }

      let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, started_on: Date.new(2025, 9, 1), finished_on: Date.new(2026, 7, 31)) }

      context "when there is no induction period" do
        it "includes the period" do
          expect(results).to include(ect_at_school_period)
        end
      end

      context "when the induction period is not ongoing" do
        before { FactoryBot.create(:induction_period, teacher: ect_at_school_period.teacher, started_on: Date.new(2025, 10, 1), finished_on: Date.new(2026, 1, 1)) }

        it "includes the period" do
          expect(results).to include(ect_at_school_period)
        end
      end

      context "when the ongoing induction period started before the placement" do
        before { FactoryBot.create(:induction_period, :unfinished, teacher: ect_at_school_period.teacher, started_on: Date.new(2025, 8, 31)) }

        it "includes the period" do
          expect(results).to include(ect_at_school_period)
        end
      end

      context "when the ongoing induction period started on the placement start date" do
        before { FactoryBot.create(:induction_period, :unfinished, teacher: ect_at_school_period.teacher, started_on: Date.new(2025, 9, 1)) }

        it "excludes the period" do
          expect(results).not_to include(ect_at_school_period)
        end
      end

      context "when the ongoing induction period started on the placement end date" do
        before { FactoryBot.create(:induction_period, :unfinished, teacher: ect_at_school_period.teacher, started_on: Date.new(2026, 7, 31)) }

        it "excludes the period" do
          expect(results).not_to include(ect_at_school_period)
        end
      end

      context "when the ongoing induction period started after the placement" do
        before { FactoryBot.create(:induction_period, :unfinished, teacher: ect_at_school_period.teacher, started_on: Date.new(2026, 8, 1)) }

        it "includes the period" do
          expect(results).to include(ect_at_school_period)
        end
      end
    end

    describe ".induction_not_completed" do
      let(:teacher_with_passed_induction) { FactoryBot.create(:teacher, :induction_passed) }
      let(:teacher_with_failed_induction) { FactoryBot.create(:teacher, :induction_failed) }

      let!(:period_1) { FactoryBot.create(:ect_at_school_period, :finished, teacher: teacher_with_passed_induction) }
      let!(:period_2) { FactoryBot.create(:ect_at_school_period, :unfinished, teacher:) }
      let!(:period_3) { FactoryBot.create(:ect_at_school_period, :finished, teacher: teacher_with_failed_induction) }

      it "returns ect periods where the teacher's induction is not completed" do
        expect(described_class.induction_not_completed).to match_array([period_2])
      end
    end

    describe "claimable and non-claimable scopes" do
      let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period, :teaching_school_hub) }
      let(:other_appropriate_body) { FactoryBot.create(:appropriate_body_period, :teaching_school_hub) }

      let(:teacher_with_qts) { FactoryBot.create(:teacher, trs_qts_awarded_on: 1.year.ago) }
      let(:teacher_without_qts) { FactoryBot.create(:teacher, trs_qts_awarded_on: nil) }
      let(:teacher_with_qts_claimed_by_different_ab) { FactoryBot.create(:teacher, trs_qts_awarded_on: 1.year.ago) }

      let!(:period_with_qts) do
        FactoryBot.create(:ect_at_school_period, :unfinished, teacher: teacher_with_qts, school_reported_appropriate_body: appropriate_body_period)
      end
      let!(:period_without_qts) do
        FactoryBot.create(:ect_at_school_period, :unfinished, teacher: teacher_without_qts, school_reported_appropriate_body: appropriate_body_period)
      end
      let!(:period_with_qts_claimed_by_different_ab) do
        FactoryBot.create(:ect_at_school_period, :unfinished, teacher: teacher_with_qts_claimed_by_different_ab, school_reported_appropriate_body: appropriate_body_period)
      end

      before do
        FactoryBot.create(:induction_period, :unfinished, appropriate_body_period: other_appropriate_body, teacher: teacher_with_qts_claimed_by_different_ab)
      end

      describe ".without_qts_award" do
        it "returns only periods where the teacher has no QTS award date" do
          results = described_class.without_qts_award

          expect(results).to include(period_without_qts)
          expect(results).not_to include(period_with_qts, period_with_qts_claimed_by_different_ab)
        end
      end

      describe ".claimed_by_different_appropriate_body" do
        it "returns only current/future periods with an active induction period for a different appropriate body" do
          results = described_class.claimed_by_different_appropriate_body

          expect(results).to include(period_with_qts_claimed_by_different_ab)
          expect(results).not_to include(period_with_qts, period_without_qts)
        end
      end

      describe ".claimable" do
        it "returns only current/future periods with QTS and not claimed by a different appropriate body" do
          results = described_class.claimable

          expect(results).to include(period_with_qts)
          expect(results).not_to include(period_without_qts, period_with_qts_claimed_by_different_ab)
        end
      end
    end
  end

  describe "declarative touch" do
    let(:instance) { FactoryBot.create(:ect_at_school_period) }

    context "target teacher" do
      let(:target) { instance.teacher }

      it_behaves_like "a declarative touch model", when_changing: %i[email], timestamp_attribute: :api_updated_at
    end
  end

  describe "#siblings" do
    let!(:teacher) { FactoryBot.create(:teacher) }
    let!(:school) { period_1.school }
    let!(:period_1) { FactoryBot.create(:ect_at_school_period, :state_funded_school, teacher:, started_on: "2022-12-01", finished_on: "2023-06-01") }
    let!(:period_2) { FactoryBot.create(:ect_at_school_period, :state_funded_school, teacher:, started_on: "2023-06-02", finished_on: "2024-01-01") }
    let!(:period_3) { FactoryBot.create(:ect_at_school_period, :teaching_school_hub_ab, teacher:, school:, started_on: "2024-01-02", finished_on: nil) }
    let!(:teacher_2_period) { FactoryBot.create(:ect_at_school_period, :teaching_school_hub_ab, school:, started_on: "2023-02-01", finished_on: "2023-07-01") }
    let(:ect_at_school_period) { FactoryBot.create(:ect_at_school_period, :teaching_school_hub_ab, teacher:, school:, started_on: "2022-01-01", finished_on: period_1.started_on - 1.day) }

    it "returns ect periods only for the specified instance's teacher excluding the instance" do
      expect(ect_at_school_period.siblings).to match_array([period_1, period_2, period_3])
    end
  end

  describe "#reported_leaving_by?" do
    subject(:period) { FactoryBot.create(:ect_at_school_period, :unfinished, reported_leaving_by_school_id: reporter_id) }

    let(:reporting_school) { FactoryBot.create(:school) }
    let(:other_school) { FactoryBot.create(:school) }

    context "when reported by the given school" do
      let(:reporter_id) { reporting_school.id }

      it "returns true" do
        expect(period.reported_leaving_by?(reporting_school)).to be true
      end
    end

    context "when reported by a different school" do
      let(:reporter_id) { reporting_school.id }

      it "returns false" do
        expect(period.reported_leaving_by?(other_school)).to be false
      end
    end

    context "when not reported" do
      let(:reporter_id) { nil }

      it "returns false" do
        expect(period.reported_leaving_by?(reporting_school)).to be false
      end
    end
  end

  describe "#leaving_reported_for_school?" do
    let(:reporting_school) { FactoryBot.create(:school) }

    context "when leaving in the future and reported by the school" do
      subject(:period) do
        FactoryBot.create(:ect_at_school_period, started_on: 1.year.ago, finished_on: 1.day.from_now,
                                                 reported_leaving_by_school_id: reporting_school.id)
      end

      it "returns true" do
        expect(period.leaving_reported_for_school?(reporting_school)).to be true
      end
    end

    context "when finished in the past" do
      subject(:period) do
        FactoryBot.create(:ect_at_school_period, started_on: 1.year.ago, finished_on: 1.day.ago,
                                                 reported_leaving_by_school_id: reporting_school.id)
      end

      it "returns false" do
        expect(period.leaving_reported_for_school?(reporting_school)).to be false
      end
    end

    context "when not reported by the school" do
      subject(:period) do
        FactoryBot.create(:ect_at_school_period, started_on: 1.year.ago, finished_on: 1.day.from_now,
                                                 reported_leaving_by_school_id: nil)
      end

      it "returns false" do
        expect(period.leaving_reported_for_school?(reporting_school)).to be false
      end
    end

    context "when reported by the school and finished_on is today" do
      subject(:period) do
        FactoryBot.create(:ect_at_school_period, started_on: 1.year.ago, finished_on: Time.zone.today,
                                                 reported_leaving_by_school_id: reporting_school.id)
      end

      it "returns true" do
        expect(period.leaving_reported_for_school?(reporting_school)).to be true
      end
    end
  end

  describe "#migrated_data_accurate?" do
    subject(:migrated_data_accurate?) { ect_at_school_period.migrated_data_accurate? }

    before do
      stub_const(
        "ECTAtSchoolPeriod::RECT_GO_LIVE_DATE",
        Date.yesterday
      )
    end

    let(:ect_at_school_period) do
      FactoryBot.build_stubbed(:ect_at_school_period, teacher:, created_at:)
    end

    context "when the teacher has not been migrated" do
      let(:teacher) do
        FactoryBot.build_stubbed(:teacher, :not_migrated)
      end

      context "when the record was created after `RECT_GO_LIVE_DATE`" do
        let(:created_at) { Time.current }

        it { is_expected.to be_truthy }
      end

      context "when the record was created before `RECT_GO_LIVE_DATE`" do
        let(:created_at) { 2.days.ago }

        it { is_expected.to be_truthy }
      end
    end

    context "when the teacher has been partially migrated" do
      let(:teacher) do
        FactoryBot.build_stubbed(:teacher, :latest_induction_records)
      end

      context "when the record was created after `RECT_GO_LIVE_DATE`" do
        let(:created_at) { Time.current }

        it { is_expected.to be_truthy }
      end

      context "when the record was created before `RECT_GO_LIVE_DATE`" do
        let(:created_at) { 2.days.ago }

        it { is_expected.to be_falsey }
      end
    end

    context "when the teacher has been fully migrated" do
      let(:teacher) do
        FactoryBot.build_stubbed(:teacher, :all_induction_records)
      end

      context "when the record was created after `RECT_GO_LIVE_DATE`" do
        let(:created_at) { Time.current }

        it { is_expected.to be_truthy }
      end

      context "when the record was created before `RECT_GO_LIVE_DATE`" do
        let(:created_at) { 2.days.ago }

        it { is_expected.to be_falsey }
      end
    end
  end
end
