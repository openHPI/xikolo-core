# frozen_string_literal: true

require 'spec_helper'

describe 'Account: Confirmations: Create', type: :request do
  subject(:resp) do
    post('/account/confirm/', params:, headers:)
    response
  end

  let(:verifier) { Account::ConfirmationsController.verifier }
  let(:email) { create(:'account_service/email', confirmed: false) }
  let(:params) { {request: verifier.generate(email.address)} }
  let(:headers)  { {} }

  it 'redirects to login' do
    expect(resp).to redirect_to '/sessions/new'
  end

  it 'enqueues confirm email job' do
    expect { resp }
      .to have_enqueued_job(NotificationService::SendConfirmEmailJob)
      .with(match(
        id: email.uuid,
        user_id: email.user_id,
        url: match(%r{/account/confirm/[^/]+$})
      ))
  end

  context 'with invalid signature' do
    let(:params) { {request: 'invalid'} }

    it 'responds with 400 Bad Request' do
      expect(resp).to have_http_status :bad_request
    end

    it 'renders custom invalid signature template' do
      expect(resp).to render_template 'account/confirmations/invalid_signature'
    end
  end
end
