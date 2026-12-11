RSpec.describe API::MentorshipTeacherArgs do
  describe ".mentor_attr_from" do
    subject { described_class.mentor_attr_from(value) }

    context "when the value is 7-digits" do
      let(:value) { "1234567" }

      it { is_expected.to eq "mentor_trn" }
    end

    context "when the value is not 7-digits" do
      let(:value) { SecureRandom.uuid }

      it { is_expected.to eq "mentor_id" }
    end

    context "when the value is blank" do
      let(:value) { "" }

      it { is_expected.to eq "mentor_id" }
    end
  end

  describe ".mentee_attr_from" do
    subject { described_class.mentee_attr_from(value) }

    context "when the value is 7-digits" do
      let(:value) { "1234567" }

      it { is_expected.to eq "mentee_trn" }
    end

    context "when the value is not 7-digits" do
      let(:value) { SecureRandom.uuid }

      it { is_expected.to eq "mentee_id" }
    end

    context "when the value is blank" do
      let(:value) { "" }

      it { is_expected.to eq "mentee_id" }
    end
  end

  describe ".teacher_args_from" do
    subject { described_class.teacher_args_from(value) }

    context "when the value is 7-digits" do
      let(:value) { "1234567" }

      it { is_expected.to eq({ trn: value }) }
    end

    context "when the value is not 7-digits" do
      let(:value) { SecureRandom.uuid }

      it { is_expected.to eq({ api_id: value }) }
    end

    context "when the value is blank" do
      let(:value) { "" }

      it { is_expected.to eq({ api_id: value }) }
    end
  end

  describe ".looks_like_a_trn?" do
    subject { described_class.looks_like_a_trn?(value) }

    context "when the value is 7-digits" do
      let(:value) { "1234567" }

      it { is_expected.to be true }
    end

    context "when the value is not 7-digits" do
      let(:value) { SecureRandom.uuid }

      it { is_expected.to be false }
    end

    context "when the value is blank" do
      let(:value) { "" }

      it { is_expected.to be false }
    end
  end
end
