RSpec.describe EmitMissingMentorshipReactionEventsJob do
  let(:lead_provider) { FactoryBot.create(:lead_provider, name: "Ambition Institute") }
  let!(:mentorship_period) { create_trained_mentorship_period(lead_provider:) }

  it "emits a created event for a mentorship the lead provider has not been told about" do
    expect { described_class.perform_now }.to emit_events(
      [:api_mentorship_created, { lead_provider:, mentorship_period: }]
    )
    expect(emitted_status).to eq(%w[access-and-support-only no-known-training])
  end

  it "emits api_mentorship_updated with mentorship-expired once the mentorship's finished_on has passed" do
    mentorship_period.update!(finished_on: 1.week.from_now.to_date)
    described_class.perform_now

    travel_to(2.weeks.from_now) do
      expect { described_class.perform_now }.to emit_events(
        [:api_mentorship_updated, { lead_provider:, mentorship_period: }]
      )
      expect(emitted_status).to eq(%w[no-access-required mentorship-expired])
    end
  end

  it "emits nothing when the lead provider is already up to date" do
    described_class.perform_now

    expect { described_class.perform_now }.not_to change(Event.api_reaction_events, :count)
  end

  it "emits an updated event for a change that was made without a recorded event" do
    described_class.perform_now
    mentorship_period.mentor.update!(email: "mentor@example.com")

    expect { described_class.perform_now }.to emit_events(
      [:api_mentorship_updated, { lead_provider:, mentorship_period: }]
    )
  end

  it "reports a failing batch and carries on with the rest" do
    stub_const("API::MentorshipsReactor::BATCH_SIZE", 1)
    other_mentorship_period = create_trained_mentorship_period(lead_provider:)
    allow(Sentry).to receive(:capture_exception)
    allow(Events::Record).to receive(:build_api_mentorship_created_event).and_call_original
    allow(Events::Record).to receive(:build_api_mentorship_created_event).with(hash_including(mentorship_period:)).and_raise("Database unavailable")

    expect { described_class.perform_now }.to emit_events(
      [:api_mentorship_created, { lead_provider:, mentorship_period: other_mentorship_period }]
    )
    expect(Sentry).to have_received(:capture_exception).with(an_instance_of(RuntimeError)).once
  end

  it "emits a deleted event when the lead provider loses the mentorship without a recorded event" do
    described_class.perform_now
    training_period = mentorship_period.mentee.training_periods.sole
    framework_agreement = training_period.framework_agreement
    training_period.destroy!

    expect { described_class.perform_now }.to emit_events(
      [:api_mentorship_deleted, { lead_provider:, mentorship_period:, framework_agreement: }]
    )
  end

  context "when analytics are enabled" do
    before do
      allow(DfE::Analytics::SendEvents).to receive(:do)
      stub_const("API::MentorshipsReactor::ANALYTICS_SLICE_SIZE", 1)
    end

    let!(:other_mentorship_period) { create_trained_mentorship_period(lead_provider:) }

    it "sends a create_entity analytics event for each inserted event, in slices" do
      allow(DfE::Analytics).to receive_messages(enabled?: true, database_events_enabled?: true)

      described_class.perform_now

      expect(DfE::Analytics::SendEvents).to have_received(:do).with([hash_including("event_type" => "create_entity", "entity_table_name" => "events")]).twice
    end

    it "sends nothing when database events are turned off" do
      allow(DfE::Analytics).to receive_messages(enabled?: true, database_events_enabled?: false)

      described_class.perform_now

      expect(DfE::Analytics::SendEvents).not_to have_received(:do)
    end
  end

  def emitted_status = mentorship_period.api_reaction_events.order(:id).last.metadata["payload"].values_at("mentorship_status", "mentorship_status_reason")

  def create_trained_mentorship_period(lead_provider:)
    school = FactoryBot.create(:school)
    ect_at_school_period = FactoryBot.create(:ect_at_school_period, school:, started_on: 1.year.ago.to_date, finished_on: nil)
    mentor_at_school_period = FactoryBot.create(:mentor_at_school_period, school:, started_on: 1.year.ago.to_date, finished_on: nil)
    school_partnership = FactoryBot.create(:school_partnership, :for_year, lead_provider:, school:)
    FactoryBot.create(:training_period, ect_at_school_period:, school_partnership:, started_on: 1.year.ago.to_date, finished_on: nil)
    FactoryBot.create(:mentorship_period, mentee: ect_at_school_period, mentor: mentor_at_school_period, started_on: 6.months.ago.to_date, finished_on: nil)
  end
end
