module Auditable
  extend ActiveSupport::Concern

  include ActiveModel::Model
  include ActiveModel::Attributes
  include ActiveModel::Dirty
  include ActiveModel::Validations::Callbacks
  include ActiveModel::Attributes::Normalization

  class_methods do
    def auditable_params
      { model_name.param_key => %i[zendesk_ticket_id note] }
    end
  end

  included do
    # @param note [String]
    attribute :note
    # @param zendesk_ticket_id [String]
    attribute :zendesk_ticket_id

    validate :current_author_must_not_be_system_author
    validates :zendesk_ticket_id,
              if: -> { Current.author&.dfe_user? && zendesk_ticket_id.present? },
              format: {
                with: /\A\d{6}\z/,
                message: "Ticket number must be 6 digits"
              }

    validate :note_or_zendesk_ticket_present,
             if: -> { Current.author&.dfe_user? }

    normalizes :zendesk_ticket_id,
               with: ->(ticket) { ticket.delete_prefix("#").strip }
  end

private

  def current_author_must_not_be_system_author
    return unless Current.author.nil? || Current.author.is_a?(Events::SystemAuthor)

    errors.add(:base, "Author must not be a system author")
  end

  def note_or_zendesk_ticket_present
    unless note.present? || zendesk_ticket_id.present?
      errors.add(:base, "Add a note or enter the Zendesk ticket number")
    end
  end
end
