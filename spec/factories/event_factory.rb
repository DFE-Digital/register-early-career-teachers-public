FactoryBot.define do
  factory(:event) do
    sequence(:heading) { |n| "Event #{n}" }
    sequence(:happened_at) { 5.minutes.ago }

    sequence(:author_email) { |n| "user#{n}@something.org" }
    sequence(:author_name) { |n| "User #{n}" }
    author_type { "appropriate_body_user" }
    event_type { Event::EVENT_TYPES.sample }

    trait(:dfe_staff_user) do
      association :user
      author_type { :dfe_staff_user }
    end

    trait(:school_user) do
      author_type { :school_user }
    end

    trait(:with_body) do
      body { Faker::Lorem.paragraph }
    end

    trait(:with_modifications) do
      modifications { ["Something has changed"] }
    end

    trait :with_ect_at_school_period do
      ect_at_school_period
    end

    trait :with_mentor_at_school_period do
      mentor_at_school_period
    end

    trait :with_training_period do
      training_period
    end

    trait :with_mentorship_period do
      mentorship_period
    end

    factory(:api_mentorship_event) do
      mentorship_period
      framework_agreement
      lead_provider { framework_agreement.lead_provider }
      author_type { "system" }
      event_type { "api_mentorship_created" }
      metadata { { payload: Event::Payloads::Mentorship.from(mentorship_period, lead_provider_id: framework_agreement.lead_provider_id).as_payload } }

      trait(:updated) do
        event_type { "api_mentorship_updated" }
      end

      trait(:deleted) do
        event_type { "api_mentorship_deleted" }
        metadata { {} }
      end
    end
  end
end
