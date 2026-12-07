# frozen_string_literal: true

require 'spec_helper'

describe 'Account: Authorizations: Delete', type: :request do
  subject(:request) { get '/dashboard/profile' }

  let(:user) { create(:'account_service/user') }
  let(:authorization) { create(:'account_service/authorization', user:, provider: 'saml') }
  let(:page) { Capybara.string(response.body) }

  before { sign_in(user:) }

  context 'with only one authorization' do
    it 'does allow deleting the last connected account' do
      authorization_id = authorization.id

      request
      expect(page).to have_text 'Single Sign-On (SAML)'
      expect(page).to have_css("a[data-method='delete'][href='/dashboard/profile/auth/#{authorization_id}']")
    end
  end

  context 'with multiple authorizations' do
    it 'does allow deleting a connected account' do
      authorization_id = authorization.id
      other_id = create(:'account_service/authorization', user:, provider: 'saml').id

      request
      expect(page).to have_text 'Single Sign-On (SAML)'
      expect(page).to have_css("a[data-method='delete'][href='/dashboard/profile/auth/#{authorization_id}']")
      expect(page).to have_css("a[data-method='delete'][href='/dashboard/profile/auth/#{other_id}']")
    end
  end
end
