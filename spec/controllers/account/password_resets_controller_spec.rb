# frozen_string_literal: true

require 'spec_helper'

describe Account::PasswordResetsController, type: :controller do
  let(:user) { create(:'account_service/user') }

  describe '#create' do
    subject(:request_reset) { post :create, params: {reset: {email:}} }

    let(:email) { user.email }

    it 'creates a password reset for the specified email address' do
      expect { request_reset }.to change { user.password_resets.count }.by(1)
      expect(response).to redirect_to root_url
    end

    context 'with an empty email address' do
      let(:email) { '' }

      it 'shows the form without creating a password reset' do
        expect { request_reset }.not_to change(AccountService::PasswordReset, :count)
        expect(response).to render_template :new
      end
    end
  end

  describe '#update' do
    subject(:reset_password) { patch :update, params: {id: reset_token, reset: {password:, password_confirmation:}} }

    let(:password) { 'new_secret123' }
    let(:password_confirmation) { password }
    let(:reset_token) { create(:'account_service/password_reset', user:).token }

    it 'changes the password when it matches the confirmation' do
      reset_password

      expect(user.reload.authenticate(password)).to eq(user)
      expect(response).to redirect_to new_session_url
    end

    context 'when the password reset token does not exist' do
      let(:reset_token) { SecureRandom.hex(32) }

      it 'renders the not-found page' do
        reset_password

        expect(response).to have_http_status(:not_found)
        expect(response).to render_template :not_found
      end
    end

    context 'when the confirmation does not match the new password' do
      let(:password_confirmation) { 'other' }

      it 'shows the form without changing the password' do
        expect { reset_password }.not_to change { user.reload.password_digest }
        expect(response).to render_template :show
      end
    end
  end
end
