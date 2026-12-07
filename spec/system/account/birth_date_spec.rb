# frozen_string_literal: true

require 'spec_helper'

# The guardian consent checkbox is shown by JavaScript once the entered date
# makes the user underage.
describe 'Account: Set the date of birth', type: :system do
  let(:user) { create(:'account_service/user', born_at: nil) }

  before do
    create(:'account_service/feature', owner: user, name: 'profile', value: 'true')
    sign_in(user:)
  end

  it 'asks underage users for the guardian consent' do
    visit '/account/birth_date'

    expect(page).to have_field 'Date of birth'
    expect(page).to have_no_field 'Disclaimer under 16 years old'

    fill_in 'Date of birth', with: Date.new(2014, 3, 4)
    check 'Disclaimer under 16 years old'
    click_on 'Save and continue'

    click_on 'Profile'
    expect(page).to have_text '04.03.2014'
  end
end
