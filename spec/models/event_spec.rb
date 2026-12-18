describe Event do
  describe "associations" do
    it { is_expected.to belong_to(:teacher).optional }
    it { is_expected.to belong_to(:appropriate_body_period).optional }
    it { is_expected.to belong_to(:induction_period).optional }
    it { is_expected.to belong_to(:induction_extension).optional }
    it { is_expected.to belong_to(:school).optional }
    it { is_expected.to belong_to(:ect_at_school_period).optional }
    it { is_expected.to belong_to(:mentor_at_school_period).optional }
    it { is_expected.to belong_to(:training_period).optional }
    it { is_expected.to belong_to(:mentorship_period).optional }
    it { is_expected.to belong_to(:schedule).optional }
    it { is_expected.to belong_to(:school_partnership).optional }
    it { is_expected.to belong_to(:lead_provider).optional }
    it { is_expected.to belong_to(:delivery_partner).optional }
    it { is_expected.to belong_to(:user).optional }
    it { is_expected.to belong_to(:framework_agreement).optional }
    it { is_expected.to belong_to(:lead_provider_delivery_partnership).optional }
    it { is_expected.to belong_to(:pending_induction_submission_batch).optional }
    it { is_expected.to belong_to(:statement).optional }
    it { is_expected.to belong_to(:statement_adjustment).optional }
    it { is_expected.to belong_to(:declaration).optional }
    it { is_expected.to belong_to(:contract_period).optional }
    it { is_expected.to belong_to(:author).class_name("User").optional }
  end

  describe "scopes" do
    describe ".earliest_first" do
      it "adds an order by clause for happened_at asc to the query" do
        expect(Event.earliest_first.to_sql).to include('ORDER BY "events"."happened_at" ASC')
      end
    end

    describe ".latest_first" do
      it "orders by happened_at desc with id desc as a tie-breaker" do
        expect(Event.latest_first.to_sql).to include('ORDER BY "events"."happened_at" DESC, "events"."id" DESC')
      end
    end

    describe ".happened_on_or_after" do
      it "filters by happened_at" do
        freeze_time do
          oldest_event = FactoryBot.create(:event, happened_at: 10.minutes.ago)
          middle_event = FactoryBot.create(:event, happened_at: 5.minutes.ago)
          newest_event = FactoryBot.create(:event, happened_at: 1.minute.ago)

          expect(Event.happened_on_or_after(15.minutes.ago)).to contain_exactly(oldest_event, middle_event, newest_event)
          expect(Event.happened_on_or_after(8.minutes.ago)).to contain_exactly(middle_event, newest_event)
          expect(Event.happened_on_or_after(5.minutes.ago)).to contain_exactly(middle_event, newest_event)
          expect(Event.happened_on_or_after(30.seconds.ago)).to be_empty
          expect(Event.happened_on_or_after(nil)).to contain_exactly(oldest_event, middle_event, newest_event)
        end
      end
    end

    describe ".with_event_type" do
      before do
        FactoryBot.create(:event, author_type: "system", event_type: :import_from_dqt)
        FactoryBot.create(:event, author_type: "system", event_type: :dfe_user_created)
      end

      it "filters by event_type" do
        expect(Event.with_event_type(:import_from_dqt).count).to eq(1)
        expect(Event.with_event_type(:dfe_user_created).count).to eq(1)
        expect(Event.with_event_type(:school_user_signs_in).count).to eq(0)
      end
    end

    describe ".event_type_starts_with" do
      it "adds a like condition so only records with the matching prefix are returned" do
        expect(Event.event_type_starts_with("foo").to_sql).to include(%(WHERE "events"."event_type" ILIKE 'foo%'))
      end
    end

    describe ".api_reaction_events and .api_creation_and_update_reaction_events" do
      it "separates API reaction events by what happened to the resource" do
        created, updated, deleted, oauth = %i[api_mentorship_created api_mentorship_updated api_mentorship_deleted api_oauth_access_token_revoked].map do |event_type|
          FactoryBot.create(:event, author_type: "system", event_type:)
        end

        expect(Event.api_reaction_events).to contain_exactly(created, updated, deleted)
        expect(Event.api_creation_and_update_reaction_events).to contain_exactly(created, updated)
        expect(Event.api_reaction_events).not_to include(oauth)
      end
    end

    describe "mentorship event scopes" do
      let(:framework_agreement) { FactoryBot.create(:framework_agreement) }
      let(:mentorship_period) { FactoryBot.create(:mentorship_period) }
      let(:event_attributes) do
        { author_type: "system", event_type: "api_mentorship_created", framework_agreement:, mentorship_period: }
      end

      describe ".api_mentorship_events and .api_mentorship_creation_and_update_events" do
        it "only includes mentorship event types even when other API reactions reference a mentorship" do
          other_reaction_type = "api_oauth_access_token_revoked"
          stub_const("Event::APIReactions::API_REACTION_EVENT_TYPES", Event::API_REACTION_EVENT_TYPES + [other_reaction_type])
          stub_const("Event::APIReactions::API_CREATE_AND_UPDATE_REACTION_EVENT_TYPES", Event::API_CREATE_AND_UPDATE_REACTION_EVENT_TYPES + [other_reaction_type])
          mentorship_period = FactoryBot.create(:mentorship_period)
          created, updated, deleted, _oauth, _unrelated = %i[
            api_mentorship_created
            api_mentorship_updated
            api_mentorship_deleted
            api_oauth_access_token_revoked
            teacher_name_updated_by_user
          ].map do |event_type|
            FactoryBot.create(:event, author_type: "system", event_type:, mentorship_period:)
          end

          expect(Event.api_mentorship_events).to contain_exactly(created, updated, deleted)
          expect(Event.api_mentorship_creation_and_update_events).to contain_exactly(created, updated)
        end
      end

      describe ".latest_api_events_for_accessible_mentorships" do
        it "selects the highest mentorship event ID independently for each mentorship and framework agreement" do
          FactoryBot.create(:event, **event_attributes, happened_at: 1.hour.ago)
          updated = FactoryBot.create(:event, **event_attributes, event_type: "api_mentorship_updated", happened_at: 2.days.ago)
          other_mentorship = FactoryBot.create(:event, **event_attributes, mentorship_period: FactoryBot.create(:mentorship_period))
          other_framework_agreement = FactoryBot.create(:event, **event_attributes, framework_agreement: FactoryBot.create(:framework_agreement))
          FactoryBot.create(:event, **event_attributes, event_type: "api_oauth_access_token_revoked")

          expect(Event.latest_api_events_for_accessible_mentorships).to contain_exactly(updated, other_mentorship, other_framework_agreement)
          expect(framework_agreement.events.latest_api_events_for_accessible_mentorships).to contain_exactly(updated, other_mentorship)
        end

        it "omits deleted mentorships until a creation follows the deletion" do
          FactoryBot.create(:event, **event_attributes)
          FactoryBot.create(:event, **event_attributes, event_type: "api_mentorship_deleted")

          expect(framework_agreement.events.latest_api_events_for_accessible_mentorships).to be_empty

          recreated = FactoryBot.create(:event, **event_attributes)

          expect(framework_agreement.events.latest_api_events_for_accessible_mentorships).to contain_exactly(recreated)
        end
      end

      describe ".for_mentor_teacher_identifier and .for_mentee_teacher_identifier" do
        it "filters by the UUID stored in the payload, excluding missing or different UUIDs" do
          mentor_id = SecureRandom.uuid
          mentee_id = SecureRandom.uuid
          mentor_event = FactoryBot.create(:event, **event_attributes, metadata: { payload: { mentor_id:, mentee_id: SecureRandom.uuid } })
          mentee_event = FactoryBot.create(:event, **event_attributes, metadata: { payload: { mentor_id: SecureRandom.uuid, mentee_id: } })
          FactoryBot.create(:event, **event_attributes, metadata: {})

          expect(framework_agreement.events.for_mentor_teacher_identifier(mentor_id)).to contain_exactly(mentor_event)
          expect(framework_agreement.events.for_mentee_teacher_identifier(mentee_id)).to contain_exactly(mentee_event)
        end

        it "ignores blank UUIDs" do
          event = FactoryBot.create(:event, **event_attributes)
          FactoryBot.create(:event, **event_attributes, framework_agreement: FactoryBot.create(:framework_agreement))

          [nil, "", " "].each do |api_id|
            expect(framework_agreement.events.for_mentor_teacher_identifier(api_id)).to contain_exactly(event)
            expect(framework_agreement.events.for_mentee_teacher_identifier(api_id)).to contain_exactly(event)
          end
        end

        it "filters by the TRN stored in the payload, excluding missing or different TRNs" do
          mentor_trn = "1234567"
          mentee_trn = "7654321"
          mentor_event = FactoryBot.create(:event, **event_attributes, metadata: { payload: { mentor_trn:, mentee_trn: "9000000" } })
          mentee_event = FactoryBot.create(:event, **event_attributes, metadata: { payload: { mentor_id: "9000001", mentee_trn: } })
          FactoryBot.create(:event, **event_attributes, metadata: {})

          expect(framework_agreement.events.for_mentor_teacher_identifier(mentor_trn)).to contain_exactly(mentor_event)
          expect(framework_agreement.events.for_mentee_teacher_identifier(mentee_trn)).to contain_exactly(mentee_event)
        end

        it "ignores blank TRNs" do
          event = FactoryBot.create(:event, **event_attributes)
          FactoryBot.create(:event, **event_attributes, framework_agreement: FactoryBot.create(:framework_agreement))

          [nil, "", " "].each do |trn|
            expect(framework_agreement.events.for_mentor_teacher_identifier(trn)).to contain_exactly(event)
            expect(framework_agreement.events.for_mentee_teacher_identifier(trn)).to contain_exactly(event)
          end
        end
      end
    end
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:heading) }
    it { is_expected.to validate_presence_of(:event_type) }
    it { is_expected.to validate_inclusion_of(:event_type).in_array(Event::EVENT_TYPES) }

    describe "#check_author_present" do
      context "when author_type is `system`" do
        subject { FactoryBot.build(:event, author_email: nil, author_name: nil, author_id: nil, author_type: "system") }

        it { is_expected.to be_valid }
      end

      context "when author_type is `lead_provider_api`" do
        subject { FactoryBot.build(:event, author_email: nil, author_name: nil, author_id: nil, author_type: "lead_provider_api") }

        it { is_expected.to be_valid }
      end

      context "when author_id and author_email are missing" do
        subject { FactoryBot.build(:event, author_email: nil, author_name: nil, author_id: nil) }

        it { is_expected.to be_invalid }

        it "states the author is missing in the email" do
          subject.valid?
          expect(subject).to have_error(:base, "Author is missing")
        end
      end
    end
  end

  describe "#happened_at" do
    it { is_expected.to validate_presence_of(:happened_at) }

    describe "future dates" do
      subject { FactoryBot.build(:event, happened_at:) }

      context "when happened_at is in the future" do
        let(:happened_at) { 1.minute.from_now }

        it { is_expected.to(be_valid) }
      end

      context "when happened_at is in the past" do
        let(:happened_at) { 1.minute.ago }

        it { is_expected.to(be_valid) }
      end
    end
  end

  describe "EVENT_TYPES" do
    it "declares every event type that Events::Record emits" do
      recorded_event_types = Rails.root.join("app/services/events/record.rb").read.scan(/event_type\s*[:=]\s*:(\w+)/).flatten

      expect(recorded_event_types).not_to be_empty
      expect(recorded_event_types - Event::EVENT_TYPES).to be_empty
    end
  end
end
