FactoryBot.define do
  factory :framework_agreement_band, class: "FrameworkAgreement::Band" do
    association :framework_agreement
    capacity { 100 }
  end
end
