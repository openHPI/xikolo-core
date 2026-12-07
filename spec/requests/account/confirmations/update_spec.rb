# frozen_string_literal: true

require 'spec_helper'

describe 'Account: Confirmations: Update', type: :request do
  subject(:resp) do
    put("/account/confirm/#{payload}", headers:)
    response
  end

  let(:verifier) { Account::ConfirmationsController.verifier }
  let(:payload) { verifier.generate(email.uuid) }
  let(:confirmed) { false }
  let(:email) { create(:'account_service/email', confirmed:) }
  let(:headers) { {} }

  it 'confirms the email address' do
    expect { resp }.to change { email.reload.confirmed? }.from(false).to(true)
    expect(response).to redirect_to '/sessions/new'
  end

  context 'with invalid signature' do
    let(:payload) { super()[0..-2] }

    it 'responds with 400 Bad Request' do
      expect(resp).to have_http_status :bad_request
    end

    it 'renders custom invalid signature template' do
      expect(resp).to render_template 'account/confirmations/invalid_signature'
    end
  end

  context 'with already confirmed email address' do
    let(:confirmed) { true }

    it 'responds with 410 Gone' do
      expect(resp).to have_http_status :gone
    end

    it { is_expected.to render_template 'account/confirmations/confirmed_token' }
  end
end
