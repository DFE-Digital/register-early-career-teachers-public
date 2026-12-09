# Be sure to restart your server when you modify this file.

# Configure parameters to be partially matched (e.g. passw matches password) and filtered from the log file.
# Use this to limit dissemination of sensitive information.
# See the ActiveSupport::ParameterFilter documentation for supported notations and behaviors.

unless Rails.application.config.bypass_filter_parameter_logging
  Rails.application.config.filter_parameters += %i[
    _key
    author_email
    author_name
    certificate
    commit
    corrected_name
    crypt
    date_of_birth
    dfe_sign_in_user_id
    email
    emails
    email_address
    first_name
    last_name
    name
    national_insurance_number
    otp
    otp_secret
    oauth_api_client_seed_credentials
    passw
    salt
    secret
    ssn
    trn
    trs_email_address
    trs_first_name
    trs_last_name
    trs_date_of_birth
    trs_national_insurance_number
    code_digest
    code_verifier
    token_digest
    token
    client_secret_digest
    client_secret
  ]

  # Match short parameters exactly to avoid redacting unrelated log fields.
  Rails.application.config.filter_parameters += [/\Aq\z/i, /\Ato\z/i]
end
