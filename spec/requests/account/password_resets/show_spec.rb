# frozen_string_literal: true

require 'spec_helper'

describe 'Account: Password Resets: Show', type: :request do
  subject(:resp) do
    get("/account/reset/#{token}", headers:)
    response
  end

  let(:token) { create(:'account_service/password_reset').token }
  let(:page)  { Capybara::Node::Simple.new(resp.body) }

  it 'responds with 200 Ok' do
    expect(resp).to have_http_status :ok
  end

  it 'renders show template' do
    page.find('form[action*=reset]').tap do |form|
      expect(form['method']).to eq 'post'
      expect(form['action']).to eq account_reset_path(token)

      expect(form).to have_field 'reset[password]', type: 'password'
      expect(form).to have_field 'reset[password_confirmation]', type: 'password'
    end
  end

  context 'with missing password reset' do
    let(:token) { SecureRandom.hex(16) }

    it 'responds with 404 Not Found' do
      expect(resp).to have_http_status :not_found
    end
  end

  context 'when the request has both an invalid format and an invalid token' do
    let(:token) { 'highLightTitle.png' }

    it 'responds with 404 Not Found' do
      expect(resp).to have_http_status :not_found
    end

    it 'shows a pretty error page' do
      expect(page).to have_text 'Invalid password reset link'
    end
  end
end
