RSpec.describe "GET /api/training/v4/ects/:teacher_identifier/mentorships", type: :request do
  let(:lead_provider) { framework_agreement.lead_provider }
  let(:api_token) { FactoryBot.create(:api_token, lead_provider:) }
  let(:framework_agreement) { FactoryBot.create(:framework_agreement) }
  let(:timestamp) { 1.day.ago }
  let(:mentee) { FactoryBot.create(:ect_at_school_period, :unfinished) }
  let(:teacher) { mentee.teacher }
  let(:mentorship_periods) do
    Array.new(3) do |index|
      started_on = mentee.started_on + index.months
      FactoryBot.create(:mentorship_period, mentee:, started_on:, finished_on: started_on + 1.month - 1.day)
    end
  end

  def create_mentorship_event(mentorship_period, type: :created, framework_agreement: self.framework_agreement, happened_at: timestamp)
    metadata = {}
    metadata[:payload] = Event::Payloads::Mentorship.from(mentorship_period, lead_provider_id: framework_agreement.lead_provider_id).as_payload unless type == :deleted

    FactoryBot.create(:event, mentorship_period:, framework_agreement:, happened_at:,
                              lead_provider: framework_agreement.lead_provider,
                              author_type: "system", event_type: "api_mentorship_#{type}", metadata:)
  end

  before do
    mentorship_periods.each do |mentorship_period|
      create_mentorship_event(mentorship_period, happened_at: timestamp - 1.day)
      create_mentorship_event(mentorship_period, type: :updated)
    end
  end

  it "returns mentorships with their latest event timestamps as updated_at when the api_id is used", :rack_attack do
    get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response).to contain_rate_limit_headers
    expect(response.parsed_body).to match_array(
      mentorship_periods.map { |mentorship_period|
        a_hash_including(
          "id" => mentorship_period.api_id,
          "updated_at" => timestamp.utc.iso8601,
          "started_on" => mentorship_period.started_on.iso8601,
          "finished_on" => mentorship_period.finished_on&.iso8601,
          "school_urn" => mentorship_period.mentee.school.urn.to_s,
          "mentor_trn" => mentorship_period.mentor.teacher.trn,
          "mentee_trn" => mentorship_period.mentee.teacher.trn,
          "mentee_id" => mentorship_period.mentee.teacher.api_id,
          "mentor_id" => mentorship_period.mentor.teacher.api_id,
          "mentor_email" => mentorship_period.mentor.email,
          "mentor_full_name" => mentorship_period.mentor.teacher.full_name
        )
      }
    )
  end

  it "returns mentorships with their latest event timestamps as updated_at when the TRN is used" do
    get "/api/training/v4/ects/#{teacher.trn}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to match_array(
      mentorship_periods.map { |mentorship_period|
        a_hash_including(
          "id" => mentorship_period.api_id,
          "updated_at" => timestamp.utc.iso8601,
          "started_on" => mentorship_period.started_on.iso8601,
          "finished_on" => mentorship_period.finished_on&.iso8601,
          "school_urn" => mentorship_period.mentee.school.urn.to_s,
          "mentor_trn" => mentorship_period.mentor.teacher.trn,
          "mentee_trn" => mentorship_period.mentee.teacher.trn,
          "mentee_id" => mentorship_period.mentee.teacher.api_id,
          "mentor_id" => mentorship_period.mentor.teacher.api_id,
          "mentor_email" => mentorship_period.mentor.email,
          "mentor_full_name" => mentorship_period.mentor.teacher.full_name
        )
      }
    )
  end

  it "returns an empty array when the teacher has no mentorship events" do
    framework_agreement.events.api_mentorship_events.destroy_all

    get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to be_empty
  end

  it "returns not found when the teacher identifier is unknown" do
    get "/api/training/v4/ects/#{SecureRandom.uuid}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to eq(
      "errors" => [{ "title" => "Resource not found", "detail" => "No teacher for the given identifier could be found." }]
    )
  end

  it "returns not found when the teacher identifier is invalid" do
    get "/api/training/v4/ects/invalid/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:not_found)
  end

  it "includes mentorships recorded for the same provider in another cohort" do
    other_framework_agreement = FactoryBot.create(:framework_agreement, :for_year,
                                                  year: framework_agreement.contract_period_year + 1, lead_provider:)
    other_mentor = FactoryBot.create(:mentor_at_school_period, :unfinished, school: mentee.school, started_on: mentee.started_on)
    other_mentorship_period = FactoryBot.create(:mentorship_period, mentee:, mentor: other_mentor,
                                                                    started_on: mentorship_periods.last.finished_on.tomorrow)
    create_mentorship_event(other_mentorship_period, framework_agreement: other_framework_agreement)

    get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).to match_array(mentorship_periods.map(&:api_id) + [other_mentorship_period.api_id])
  end

  it "excludes mentorships recorded for another teacher with the same provider" do
    other_mentorship_period = FactoryBot.create(:mentorship_period)
    create_mentorship_event(other_mentorship_period, framework_agreement:)

    get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).not_to include(other_mentorship_period.api_id)
  end

  it "excludes mentorships recorded only for another provider" do
    other_framework_agreement = FactoryBot.create(:framework_agreement, :for_year, year: framework_agreement.contract_period_year)
    other_mentor = FactoryBot.create(:mentor_at_school_period, :unfinished, school: mentee.school, started_on: mentee.started_on)
    other_mentorship_period = FactoryBot.create(:mentorship_period, mentee:, mentor: other_mentor,
                                                                    started_on: mentorship_periods.last.finished_on.tomorrow)
    create_mentorship_event(other_mentorship_period, framework_agreement: other_framework_agreement)

    get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).not_to include(other_mentorship_period.api_id)
  end

  it "excludes a mentorship when its latest event for the framework agreement is a deletion" do
    create_mentorship_event(mentorship_periods.first, type: :deleted, happened_at: timestamp + 1.hour)

    get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).not_to include(mentorship_periods.first.api_id)
  end

  it "returns a mentorship when a creation follows its deletion" do
    create_mentorship_event(mentorship_periods.first, type: :deleted, happened_at: timestamp + 1.hour)
    create_mentorship_event(mentorship_periods.first, happened_at: timestamp + 2.hours)

    get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("id")).to match_array(mentorship_periods.map(&:api_id))
  end

  describe "filtering" do
    it "filters by mentor_teacher_identifier as an api_id" do
      mentor = mentorship_periods.first.mentor.teacher

      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { mentor_teacher_identifier: mentor.api_id }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_periods.first.api_id])
    end

    it "filters by mentor_teacher_identifier as a TRN" do
      mentor = mentorship_periods.first.mentor.teacher

      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { mentor_teacher_identifier: mentor.trn }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_periods.first.api_id])
    end

    it "returns an empty array when the mentor_teacher_identifier does not match" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { mentor_teacher_identifier: SecureRandom.uuid }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to be_empty
    end

    it "filters by updated_since" do
      updated_since = timestamp + 1.hour
      create_mentorship_event(mentorship_periods.first, type: :updated, happened_at: updated_since)
      create_mentorship_event(mentorship_periods.second, happened_at: updated_since + 1.hour)

      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { updated_since: updated_since.iso8601 }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_periods.second.api_id, mentorship_periods.first.api_id])
    end

    it "ignores a blank filter parameter" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { updated_since: "", mentor_teacher_identifier: "" }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to match_array(mentorship_periods.map(&:api_id))
    end

    it "rejects an invalid updated_since timestamp" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { updated_since: "not-a-timestamp" }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:bad_request)
      expect(response.parsed_body).to eq(
        "errors" => [{ "title" => "Bad request", "detail" => "The updated_since must be a valid ISO 8601 timestamp." }]
      )
    end
  end

  it "returns mentorships in reverse chronological order based on their latest events" do
    timestamps = [timestamp + 1.hour, timestamp + 5.hours, timestamp + 2.hours]

    mentorship_periods.zip(timestamps).each do |mentorship_period, happened_at|
      create_mentorship_event(mentorship_period, type: :updated, happened_at:)
    end

    get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.pluck("updated_at")).to eq(timestamps.sort.reverse.map { |timestamp| timestamp.utc.iso8601 })
  end

  describe "pagination" do
    before { stub_const("Pagy::OPTIONS", Pagy::OPTIONS.merge(api_per_page: 1, api_max_per_page: 2)) }

    it "has pagination headers" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

      expect(response).to have_pagination_headers
    end

    it "defaults to the first page with the configured page size" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships", headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_periods.last.api_id])
    end

    it "returns the requested number of mentorships" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { limit: 2 }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id").count).to eq(2)
    end

    it "caps the page size at the configured maximum" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { limit: 3 }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq(mentorship_periods.last(2).reverse.map(&:api_id))
    end

    it "returns an empty array beyond the last page" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { page: 3, limit: 2 }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to be_empty
    end

    it "treats decimal page numbers as their integer part" do
      get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
          params: { page: 2.2 }, headers: api_headers(token: api_token.token)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.pluck("id")).to eq([mentorship_periods.second.api_id])
    end

    [{ page: 0 }, { page: -1 }, { page: "two" }, { limit: 0 }, { limit: -1 }, { limit: "two" }].each do |pagination_params|
      it "returns bad request for pagination parameters: #{pagination_params}" do
        get "/api/training/v4/ects/#{teacher.api_id}/mentorships",
            params: pagination_params, headers: api_headers(token: api_token.token)

        page_key, page_value = pagination_params.first

        expect(response).to have_http_status(:bad_request)
        expect(response.parsed_body).to match(
          "errors" => [
            {
              "title" => "Bad request",
              "detail" => /expected :#{page_key} >= 1; got "#{page_value}"/
            }
          ]
        )
      end
    end
  end
end
