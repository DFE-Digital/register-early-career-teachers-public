RSpec.describe API::TeacherIdentifier do
  describe ".resolve" do
    let(:uuid) { SecureRandom.uuid }
    let(:trn) { "1234567" }

    def resolve(teacher_identifier)
      described_class.resolve(teacher_identifier) do |identifier|
        identifier.uuid { |value| "uuid:#{value}" }
        identifier.trn { |value| "trn:#{value}" }
      end
    end

    it "yields to the trn block and returns its result when the identifier is a 7-digit TRN" do
      expect(resolve(trn)).to eq("trn:#{trn}")
    end

    it "yields to the uuid block and returns its result when the identifier is not a TRN" do
      expect(resolve(uuid)).to eq("uuid:#{uuid}")
    end

    it "treats a blank identifier as a uuid" do
      expect(resolve("")).to eq("uuid:")
    end

    it "treats a nil identifier as a uuid" do
      expect(resolve(nil)).to eq("uuid:")
    end

    it "treats identifiers of the wrong length as a uuid" do
      expect(resolve("123456")).to eq("uuid:123456")
      expect(resolve("12345678")).to eq("uuid:12345678")
    end

    it "only calls the block matching the identifier type" do
      uuid_block = ->(_) { raise "uuid block should not be called" }

      result = described_class.resolve(trn) do |identifier|
        identifier.uuid(&uuid_block)
        identifier.trn { |value| value }
      end

      expect(result).to eq(trn)
    end

    it "returns nil when no matching block is given" do
      result = described_class.resolve(trn) { |identifier| identifier.uuid { |value| value } }

      expect(result).to be_nil
    end

    it "returns nil when the matching block returns nil" do
      result = described_class.resolve(uuid) { |identifier| identifier.uuid { nil } }

      expect(result).to be_nil
    end
  end

  describe ".new" do
    it "is private" do
      expect { described_class.new("1234567") }.to raise_error(NoMethodError)
    end
  end

  describe "#result" do
    subject(:instance) do
      instance = nil
      described_class.resolve(teacher_identifier) do |identifier|
        instance = identifier
        identifier.uuid { |v| "uuid:#{v}" }
        identifier.trn { |v| "trn:#{v}" }
      end
      instance
    end

    context "with a TRN" do
      let(:teacher_identifier) { "1234567" }

      it { expect(instance.result).to eq("trn:1234567") }
    end

    context "with a uuid" do
      let(:teacher_identifier) { "abc" }

      it { expect(instance.result).to eq("uuid:abc") }
    end
  end
end
