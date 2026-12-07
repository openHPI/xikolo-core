# frozen_string_literal: true

require 'spec_helper'

describe 'Account: Confirmations: Show', type: :request do
  subject(:resp) do
    get("/account/confirm/#{payload}", headers:)
    response
  end

  let(:verifier) { Account::ConfirmationsController.verifier }
  let(:payload) { verifier.generate(email_id) }
  let(:email_id) { create(:'account_service/email', confirmed: false).uuid }
  let(:headers) { {} }

  it 'responds with 200 Ok' do
    expect(resp).to have_http_status :ok
  end

  it 'renders show template' do
    expect(resp).to render_template 'account/confirmations/show'
  end

  context 'with not found email resource' do
    let(:email_id) { SecureRandom.uuid }

    it 'renders custom confirmation failed template' do
      expect(resp.body).to include('The confirmation period for your account has already ended')
    end

    it 'responds with 404 Not Found' do
      expect(resp).to have_http_status :not_found
    end
  end

  context 'with invalid payload' do
    let(:payload) { 'invalid' }

    it 'responds with 400 Bad Request' do
      expect(resp).to have_http_status :bad_request
    end

    it 'renders custom invalid signature template' do
      expect(resp).to render_template 'account/confirmations/invalid_signature'
    end
  end
end
