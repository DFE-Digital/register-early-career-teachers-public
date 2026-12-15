class API::TeacherIdentifier
  private_class_method :new

  attr_reader :uuid_result, :trn_result

  def self.resolve(teacher_identifier, &block)
    instance = new(teacher_identifier)
    yield instance
    [instance.uuid_result, instance.trn_result].compact.first
  end

  def initialize(teacher_identifier)
    @teacher_identifier = teacher_identifier
    @trn_result = @uuid_result = nil
  end

  def uuid(&block)
    @uuid_result = yield @teacher_identifier unless looks_like_a_trn?
  end

  def trn(&block)
    @trn_result = yield @teacher_identifier if looks_like_a_trn?
  end

  def result
    [@uuid_result, @trn_result].compact.first
  end

private

  def looks_like_a_trn?
    @teacher_identifier.to_s.match?(Teacher::TRN_FORMAT)
  end
end
