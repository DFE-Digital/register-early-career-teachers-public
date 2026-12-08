class Event::Payloads::Mentorship
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :id, :string
  attribute :started_on, :date
  attribute :finished_on, :date
  attribute :school_urn, :string
  attribute :mentor_trn, :string
  attribute :mentee_trn, :string
  attribute :mentee_id, :string
  attribute :mentor_id, :string
  attribute :mentor_email, :string
  attribute :mentor_full_name, :string
  attribute :updated_at, :datetime

  def self.dependencies
    [{ mentor: :teacher, mentee: %i[teacher school] }]
  end

  def self.from(mentorship_period)
    new(
      id: mentorship_period.api_id,
      started_on: mentorship_period.started_on,
      finished_on: mentorship_period.finished_on,
      school_urn: mentorship_period.mentee.school.urn,
      mentor_trn: mentorship_period.mentor.teacher.trn,
      mentee_trn: mentorship_period.mentee.teacher.trn,
      mentee_id: mentorship_period.mentee.teacher.api_id,
      mentor_id: mentorship_period.mentor.teacher.api_id,
      mentor_email: mentorship_period.mentor.email,
      mentor_full_name: mentorship_period.mentor.teacher.full_name
    )
  end

  def initialize(event = nil, **attributes)
    if event
      payload = event.metadata.fetch("payload").merge("updated_at" => event.happened_at)
      super(payload.merge(attributes.stringify_keys))
    else
      super(attributes)
    end
  end

  def as_payload = attributes.except("updated_at").as_json
end
