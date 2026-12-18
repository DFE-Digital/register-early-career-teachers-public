RSpec.describe "GET /api/training/v4/cohorts/:year/mentorships", type: :request do
  let(:lead_provider) { framework_agreement.lead_provider }
  let(:api_token) { FactoryBot.create(:api_token, lead_provider:) }
  let(:cohort) { framework_agreement.contract_period_year }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement) }
  let(:mentorship_periods) { FactoryBot.create_list(:mentorship_period, 3) }
  let(:timestamp) { 1.day.ago }

  before do
    mentorship_periods.each do |mentorship_period|
      FactoryBot.create(:api_mentorship_event, mentorship_period:, framework_agreement:, happened_at: timestamp - 1.day)
      FactoryBot.create(:api_mentorship_event, :updated, mentorship_period:, framework_agreement:, happened_at: timestamp)
    end
  end

  it "returns mentorships with their latest event timestamps as the updated_at", :rack_attack do
    get "/api/training/v4/cohorts/#{cohort}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response).to contain_rate_limit_headers
    expect(response).to contain_mentorships(mentorship_periods, updated_at: timestamp)
  end

  it "returns an empty array when the framework agreement has no mentorship events" do
    framework_agreement.events.api_mentorship_events.destroy_all

    get "/api/training/v4/cohorts/#{cohort}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to be_empty
  end

  it "returns not found when the cohort is invalid" do
    get "/api/training/v4/cohorts/invalid/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to eq(
      "errors" => [{ "title" => "Resource not found", "detail" => "No cohort for the given year could be found." }]
    )
  end

  it "excludes mentorships recorded for the same provider in another cohort" do
    other_framework_agreement = FactoryBot.create(:framework_agreement, :for_year, year: cohort + 1, lead_provider:)
    other_mentorship_period = FactoryBot.create(:mentorship_period)
    FactoryBot.create(:api_mentorship_event, mentorship_period: other_mentorship_period, framework_agreement: other_framework_agreement, happened_at: timestamp)

    get "/api/training/v4/cohorts/#{cohort}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).to match_array(mentorship_periods.map(&:api_id))
  end

  it "excludes mentorships recorded for another provider in the same cohort" do
    other_lead_provider = FactoryBot.create(:lead_provider)
    other_framework_agreement = FactoryBot.create(:framework_agreement, :for_year, year: cohort, lead_provider: other_lead_provider)
    other_mentorship_period = FactoryBot.create(:mentorship_period)

    FactoryBot.create(:api_mentorship_event, mentorship_period: other_mentorship_period, framework_agreement: other_framework_agreement, happened_at: timestamp)

    get "/api/training/v4/cohorts/#{cohort}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).to match_array(mentorship_periods.map(&:api_id))
  end

  it "excludes a mentorship when its latest event for the framework agreement is a deletion" do
    FactoryBot.create(:api_mentorship_event, :deleted, mentorship_period: mentorship_periods.first, framework_agreement:, happened_at: timestamp + 1.hour)

    get "/api/training/v4/cohorts/#{cohort}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).not_to include(mentorship_periods.first.api_id)
  end

  it "ignores deletion events for other framework agreements" do
    other_lead_provider = FactoryBot.create(:lead_provider)
    other_provider_agreement = FactoryBot.create(:framework_agreement, :for_year, year: cohort, lead_provider: other_lead_provider)
    other_cohort_agreement = FactoryBot.create(:framework_agreement, :for_year, year: cohort + 1, lead_provider:)

    [other_provider_agreement, other_cohort_agreement].each do |other_framework_agreement|
      FactoryBot.create(:api_mentorship_event, :deleted, mentorship_period: mentorship_periods.first, framework_agreement: other_framework_agreement, happened_at: timestamp + 1.hour)
    end

    get "/api/training/v4/cohorts/#{cohort}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).to match_array(mentorship_periods.map(&:api_id))
  end

  it "returns a mentorship when a creation follows its deletion" do
    FactoryBot.create(:api_mentorship_event, :deleted, mentorship_period: mentorship_periods.first, framework_agreement:, happened_at: timestamp + 1.hour)
    FactoryBot.create(:api_mentorship_event, mentorship_period: mentorship_periods.first, framework_agreement:, happened_at: timestamp + 2.hours)

    get "/api/training/v4/cohorts/#{cohort}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).to match_array(mentorship_periods.map(&:api_id))
  end

  describe "filtering" do
    it "filters by mentee_teacher_identifier as an api_id" do
      mentorship_period = mentorship_periods.first
      mentee = mentorship_period.mentee.teacher

      get "/api/training/v4/cohorts/#{cohort}/mentorships",
          params: { mentee_teacher_identifier: mentee.api_id },
          headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_period.api_id])
    end

    it "filters by mentee_teacher_identifier as a TRN" do
      mentorship_period = mentorship_periods.first
      mentee = mentorship_period.mentee.teacher

      get "/api/training/v4/cohorts/#{cohort}/mentorships",
          params: { mentee_teacher_identifier: mentee.trn },
          headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_period.api_id])
    end

    it "filters by mentor_teacher_identifier as an api_id" do
      mentorship_period = mentorship_periods.last
      mentor = mentorship_period.mentor.teacher

      get "/api/training/v4/cohorts/#{cohort}/mentorships",
          params: { mentor_teacher_identifier: mentor.api_id },
          headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_period.api_id])
    end

    it "filters by mentor_teacher_identifier as a TRN" do
      mentorship_period = mentorship_periods.last
      mentor = mentorship_period.mentor.teacher

      get "/api/training/v4/cohorts/#{cohort}/mentorships",
          params: { mentor_teacher_identifier: mentor.trn },
          headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_period.api_id])
    end

    it "filters by updated_since" do
      updated_since = timestamp + 1.hour
      FactoryBot.create(:api_mentorship_event, :updated, mentorship_period: mentorship_periods.first, framework_agreement:, happened_at: updated_since)
      FactoryBot.create(:api_mentorship_event, mentorship_period: mentorship_periods.second, framework_agreement:, happened_at: updated_since + 1.hour)

      get "/api/training/v4/cohorts/#{cohort}/mentorships",
          params: { updated_since: updated_since.iso8601 },
          headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_periods.second.api_id, mentorship_periods.first.api_id])
    end
  end

  it "returns mentorships in reverse chronological order based on their latest events" do
    timestamps = [timestamp + 1.hour, timestamp + 5.hours, timestamp + 2.hours]

    mentorship_periods.zip(timestamps).each do |mentorship_period, happened_at|
      FactoryBot.create(:api_mentorship_event, :updated, mentorship_period:, framework_agreement:, happened_at:)
    end

    get "/api/training/v4/cohorts/#{cohort}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("updated_at")).to eq(timestamps.sort.reverse.map { |timestamp| timestamp.utc.iso8601 })
  end

  it "paginates the mentorships" do
    get "/api/training/v4/cohorts/#{cohort}/mentorships",
        params: { page: 2, limit: 1 }, headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).to eq([mentorship_periods.second.api_id])
    expect(response).to have_pagination_headers
  end
end
