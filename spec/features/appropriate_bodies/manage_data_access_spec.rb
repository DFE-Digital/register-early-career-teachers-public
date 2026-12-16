RSpec.describe "Managing data access for applications" do
  let(:appropriate_body) { FactoryBot.create(:appropriate_body_period, name: "Golden Leaf Teaching Hub") }
  let!(:first_authorization) do
    FactoryBot.create(
      :api_oauth_authorization,
      :with_token,
      appropriate_body_period: appropriate_body,
      client: FactoryBot.create(:api_oauth_client, name: "Alpha application")
    )
  end
  let!(:second_authorization) do
    FactoryBot.create(
      :api_oauth_authorization,
      :with_token,
      appropriate_body_period: appropriate_body,
      client: FactoryBot.create(:api_oauth_client, name: "Zulu application")
    )
  end

  scenario "cancelling and confirming application access revocation" do
    given_i_am_signed_in_as_an_appropriate_body_user
    when_i_visit_the_manage_data_access_page
    then_i_see_a_list_of_active_applications_for_the_appropriate_body

    when_i_choose_to_revoke_the_second_application
    then_i_am_taken_to_the_confirmation_page_for_the_second_application

    when_i_cancel_and_go_back
    then_i_return_to_the_manage_data_access_page
    and_i_see_both_applications_are_active

    when_i_choose_to_revoke_the_first_application
    and_i_click_confirm
    then_i_see_the_revocation_confirmation_page
    when_i_return_to_manage_data_access
    and_i_see_the_first_application_has_been_removed_from_the_list
  end

private

  def given_i_am_signed_in_as_an_appropriate_body_user
    sign_in_as_appropriate_body_user(appropriate_body:)
  end

  def when_i_visit_the_manage_data_access_page
    page.goto(ab_authorizations_path)

    expect(page).to have_path(ab_authorizations_path)
  end

  def then_i_see_a_list_of_active_applications_for_the_appropriate_body
    expect(page.locator("tbody tr")).to have_count(2)
    expect(page.get_by_text("Alpha application", exact: true)).to be_visible
    expect(page.get_by_text("Zulu application", exact: true)).to be_visible
  end

  def when_i_choose_to_revoke_the_second_application
    page.locator("tbody tr").nth(1).get_by_role("link", name: "Remove access").click
  end

  def then_i_am_taken_to_the_confirmation_page_for_the_second_application
    expect(page).to have_path(confirm_ab_authorization_revocation_request_path(second_authorization))
    expect(page.get_by_role("heading", name: "Confirm you want to remove access for Zulu application")).to be_visible
  end

  def when_i_cancel_and_go_back
    page.get_by_role("link", name: "Cancel and return to Manage data access").click
  end

  def then_i_return_to_the_manage_data_access_page
    expect(page).to have_path(ab_authorizations_path)
  end

  alias_method :and_i_see_both_applications_are_active, :then_i_see_a_list_of_active_applications_for_the_appropriate_body

  def when_i_choose_to_revoke_the_first_application
    page.locator("tbody tr").nth(0).get_by_role("link", name: "Remove access").click
    expect(page).to have_path(confirm_ab_authorization_revocation_request_path(first_authorization))
    expect(page.get_by_role("heading", name: "Confirm you want to remove access for Alpha application")).to be_visible
  end

  def and_i_click_confirm
    page.get_by_role("button", name: "Confirm remove access").click
  end

  def then_i_see_the_revocation_confirmation_page
    expect(page).to have_path(confirmation_ab_authorization_revocation_request_path(first_authorization))
    expect(page.get_by_role("heading", name: "Access to send data to DfE removed")).to be_visible
    expect(page.get_by_text("Alpha application can no longer send #{appropriate_body.display_name} data to DfE.", exact: true)).to be_visible
    expect(page.locator(".govuk-notification-banner")).not_to be_visible
  end

  def when_i_return_to_manage_data_access
    page.get_by_role("link", name: "Return to Manage data access").click
    expect(page).to have_path(ab_authorizations_path)
  end

  def and_i_see_the_first_application_has_been_removed_from_the_list
    expect(page.locator("tbody tr")).to have_count(1)
    expect(page.get_by_text("Alpha application", exact: true)).not_to be_visible
    expect(page.get_by_text("Zulu application", exact: true)).to be_visible
  end
end
