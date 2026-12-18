class API::OAuth::Client < ApplicationRecord
  GRANT_TYPES = %w[authorization_code].freeze
  BLACKLISTED_HOSTS = %w[localhost ngrok.io ngrok.app ngrok.dev ngrok-free.app].freeze

  has_secure_token :client_id, on: :initialize

  has_many :authorizations, dependent: :destroy

  attribute :grant_types, default: -> { GRANT_TYPES }

  # we need to temporarily see the secret to make it available to the client.
  attr_reader :client_secret

  after_initialize :assign_client_secret, if: -> { new_record? && !client_secret_digest? }

  normalizes :name, with: -> { it.squish }
  normalizes :redirect_uris, with: -> { it.compact_blank.map(&:strip).uniq }
  normalizes :grant_types, with: -> { it.compact_blank.uniq }

  validates :name, presence: { message: "Enter a name" }, uniqueness: { message: "An API client with this name already exists" }
  validates :client_id, presence: true, uniqueness: true
  validates :client_secret_digest, presence: true, length: { is: 64 }
  validates :redirect_uris, presence: { message: "Enter at least one redirect URI" }
  validates :grant_types, presence: true, inclusion: { in: GRANT_TYPES, allow_blank: true }
  validate :redirect_uris_are_well_formed, if: :redirect_uris
  validate :redirect_uris_are_not_blacklisted, if: -> { Rails.env.production? && !any_malformed_urls? }

  def short_name = name.parameterize

  def rotate_client_secret = assign_client_secret

  def secret_matches?(secret:)
    secret_digest = Digest::SHA256.hexdigest(secret)
    ActiveSupport::SecurityUtils.secure_compare(client_secret_digest, secret_digest)
  end

  def authorization_for(code:)
    code_digest = Digest::SHA256.hexdigest(code)
    authorizations.find_by(code_digest:)
  end

  def active_authorization_for_token(token:) = authorizations.active.with_token(token).take

private

  def assign_client_secret
    @client_secret = SecureRandom.base58(32)
    self.client_secret_digest = Digest::SHA256.hexdigest(@client_secret)
  end

  def redirect_uris_are_well_formed
    errors.add(:redirect_uris, :invalid, message: "Enter redirect URIs in the correct format, like https://example.com/callback") if any_malformed_urls?
  end

  def redirect_uris_are_not_blacklisted
    errors.add(:redirect_uris, "Redirect URIs must use HTTPS and a public host") if any_blacklisted_urls?
  end

  def any_malformed_urls? = redirect_uris&.any? { malformed?(it) }
  def any_blacklisted_urls? = redirect_uris&.any? { blacklisted?(it) }

  def malformed?(redirect_uri)
    uri = URI.parse(redirect_uri)
    !uri.is_a?(URI::HTTP) || uri.host.blank? || !uri.fragment.nil?
  rescue URI::InvalidURIError
    true
  end

  def blacklisted?(redirect_uri)
    uri = URI.parse(redirect_uri)
    host = uri.host.downcase
    !uri.is_a?(URI::HTTPS) || BLACKLISTED_HOSTS.any? { host == it || host.end_with?(".#{it}") }
  end
end
