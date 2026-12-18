RSpec.describe ISO8601DateValidator, type: :model do
  let(:model_class) do
    Class.new do
      include ActiveModel::Model

      attr_accessor :date

      validates :date, iso8601_date: true
    end
  end

  it "accepts a date written as YYYY-MM-DD" do
    expect(model_class.new(date: "2001-05-13")).to be_valid
  end

  it "ignores blanks" do
    expect(model_class.new(date: "")).to be_valid
    expect(model_class.new(date: nil)).to be_valid
  end

  it "rejects valid dates in the wrong format" do
    ["13/05/2001", "2001-5-13", "20010513", "13 May 2001", "2001-05-13T10:00:00Z", " 2001-05-13 ", 20_010_513].each do |date|
      model = model_class.new(date:)

      expect(model).to be_invalid
      expect(model.errors.messages_for(:date)).to eq(["Must be a valid ISO 8601 date in the format YYYY-MM-DD"])
    end
  end

  it "rejects invalid dates" do
    expect(model_class.new(date: "2001-02-30")).to be_invalid
    expect(model_class.new(date: "banana")).to be_invalid
  end
end
