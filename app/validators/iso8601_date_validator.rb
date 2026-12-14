class ISO8601DateValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    return if value.blank? || iso8601_date?(value)

    record.errors.add(attribute, "Must be a valid ISO 8601 date in the format YYYY-MM-DD")
  end

private

  def iso8601_date?(value)
    value.is_a?(String) && Date.strptime(value, "%Y-%m-%d").iso8601 == value
  rescue Date::Error
    false
  end
end
