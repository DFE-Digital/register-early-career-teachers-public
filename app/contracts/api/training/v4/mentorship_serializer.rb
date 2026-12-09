class API::Training::V4::MentorshipSerializer < Blueprinter::Base
  include SelfDocumentable::Serializer

  schema description: "A mentorship."

  schema_field :id, type: :string, format: :uuid, description: "The mentorship UUID.", example: "123235e7-16f9-4d5d-92c1-16e1715445c3"
  schema_field :started_on, type: :string, format: :date, description: "The first day of the mentorship.", example: "2026-09-14"
  schema_field :finished_on, type: :string, format: :date, nullable: true, description: "The mentorship finish date, or null for an ongoing mentorship.", example: "2026-09-15"
  schema_field :school_urn, type: :string, description: "The school's URN.", example: "123456"
  schema_field :mentor_trn, type: :string, description: "The mentor's TRN.", example: "1234567"
  schema_field :mentee_trn, type: :string, description: "The mentee's TRN.", example: "7654321"
  schema_field :mentee_id, type: :string, format: :uuid, description: "The mentee's UUID.", example: "58156671-04f6-4ea6-8866-3d9c912e2ef2"
  schema_field :mentor_id, type: :string, format: :uuid, description: "The mentor's UUID.", example: "12280107-1df9-40e5-91c5-7ae0c90d2f0a"
  schema_field :mentor_email, type: :string, format: :email, description: "The mentor's email at this school.", example: "mentor@example.com"
  schema_field :mentor_full_name, type: :string, description: "The mentor's full name.", example: "John Doe"
  schema_field :mentorship_status, type: :string, enum: %w[no-access-required access-and-support-only available-to-train], description: "The mentorship status.", example: "available-to-train"
  schema_field :mentorship_status_reason, type: :string, enum: %w[mentorship-expired ect-finished-training-with-provider completed-training available-to-train mentor-training-elsewhere mentor-not-currently-training no-known-training], description: "The mentorship status reason.", example: "available-to-train"
  schema_field :updated_at, type: :string, format: "date-time", description: "The timestamp that the mentorship was last updated.", example: "2026-09-14T12:34:56Z"
end
