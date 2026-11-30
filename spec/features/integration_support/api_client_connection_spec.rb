RSpec.describe "Integration support API client connection" do
  let(:golden_leaf_teaching_school_hub) { FactoryBot.create(:appropriate_body_period, name: "Golden Leaf Teaching School Hub") }
  let(:umber_teaching_school_hub) { FactoryBot.create(:appropriate_body_period, name: "Umber Teaching School Hub") }

  before do
    allow(Rails.application.config).to receive(:enable_api_test_client).and_return(true)

    given_i_am_signed_in_as_an_admin
    when_i_create_a_test_client
    then_i_am_asked_to_sign_in_as_an_appropriate_body_user
  end

  scenario "authorising a client, obtaining and revoking an access token" do
    given_i_request_authorization_for(golden_leaf_teaching_school_hub, when_signed_in_as: golden_leaf_teaching_school_hub)
    then_my_client_is_preselected

    when_i_start_the_authorisation_request
    then_i_am_asked_to_authorise_the_client

    when_i_authorise_the_client
    then_i_am_redirected_back_with_a_code

    when_i_exchange_the_code_for_an_access_token
    then_i_receive_an_access_token

    when_i_revoke_the_access_token
    then_the_access_token_is_revoked
  end

  scenario "authorising a different appropriate body is denied" do
    given_i_request_authorization_for(umber_teaching_school_hub, when_signed_in_as: golden_leaf_teaching_school_hub)
    then_my_client_is_preselected

    when_i_start_the_authorisation_request
    then_i_am_redirected_back_with_an_error
  end

  scenario "cancelling the authorisation request" do
    given_i_request_authorization_for(golden_leaf_teaching_school_hub, when_signed_in_as: golden_leaf_teaching_school_hub)
    then_my_client_is_preselected

    when_i_start_the_authorisation_request
    when_i_cancel_the_authorisation_request
    then_i_am_redirected_back_with_an_error
  end

private

  def given_i_request_authorization_for(appropriate_body, when_signed_in_as:)
    sign_in_as_appropriate_body_user(appropriate_body: when_signed_in_as)

    page.goto("/integration-support/api-client-connection/new")
    page.get_by_label("Appropriate body ID").select_option(label: appropriate_body.name)
  end

  def given_i_am_signed_in_as_an_admin
    sign_in_as_dfe_user(role: :admin)
  end

  def when_i_create_a_test_client
    page.goto("/integration-support/api-clients/new")
    page.get_by_label("Name").fill("Test Client")
    page.get_by_role("button", name: "Create client").click
  end

  def then_i_am_asked_to_sign_in_as_an_appropriate_body_user
    expect(page.locator("body")).to contain_text("You must be signed in as an appropriate body user to start an authorization request.")
  end

  def then_my_client_is_preselected
    expect(page.locator("select[name='integration_support_api_client_connection[client_id]'] option:checked")).to have_text("Test Client")
  end

  def when_i_start_the_authorisation_request
    page.get_by_role("button", name: "Start authorization request").click
  end

  def then_i_am_asked_to_authorise_the_client
    expect(page.locator("body")).to contain_text(
      "Allow Test Client to send Golden Leaf Teaching School Hub data to Department for Education (DfE)"
    )
  end

  def when_i_authorise_the_client
    page.get_by_role("button", name: "Allow access and return to Test Client").click
  end

  def then_i_am_redirected_back_with_a_code
    expect(page).to have_path("/integration-support/api-client-connection")
    expect(page.locator("body")).to contain_text("Successfully redirected")
    expect(page.locator("body")).to contain_text("code")
    expect(page.locator("body")).to contain_text("state")
  end

  def then_i_am_redirected_back_with_an_error
    expect(page.locator("body")).to contain_text("Redirected with errors")
    expect(page.locator("body")).to contain_text("access_denied")
  end

  def when_i_exchange_the_code_for_an_access_token
    page.get_by_role("button", name: "Exchange code for token").click
  end

  def then_i_receive_an_access_token
    expect(page.locator("pre")).to contain_text("access_token")
  end

  def when_i_revoke_the_access_token
    page.get_by_role("link", name: "Revoke access token").click
    page.get_by_role("button", name: "Revoke token").click
  end

  def when_i_cancel_the_authorisation_request
    page.get_by_role("button", name: "Cancel and return to Test Client").click
  end

  def then_the_access_token_is_revoked
    expect(page.locator("body")).to contain_text("Revoke access token")
    expect(page.locator("body")).to contain_text("Empty response body")
  end
end
