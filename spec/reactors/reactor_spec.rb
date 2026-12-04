RSpec.describe Reactor do
  describe ".dispatch" do
    it "does not react to reactions" do
      mentorship_period = FactoryBot.create(:mentorship_period)
      framework_agreement = FactoryBot.create(:framework_agreement)

      expect {
        Events::Record.record_api_mentorship_created_event!(framework_agreement:, mentorship_period:, in_reaction_to: nil, payload: {})
      }.not_to have_enqueued_job(Events::ReactToEventJob)
    end
  end
end
