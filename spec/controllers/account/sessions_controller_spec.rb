# frozen_string_literal: true

require 'spec_helper'

describe Account::SessionsController, type: :controller do
  let(:valid_email) { 'p3k@example.de' }
  let(:valid_password) { 'PASSmaster3000' }
  let(:connect_auth_id) { SecureRandom.uuid }

  describe '#new' do
    subject(:action) { -> { get :new, params: } }

    let(:params) { {} }

    context 'without parameters' do
      it 'renders login form' do
        action.call
        expect(response).to render_template(:new)
      end
    end

    context 'with connect_auth_id and post request' do
      subject(:action) { -> { post :new, params: } }

      let(:params) { {connect_auth_id:} }

      it 'renders login form' do
        action.call
        expect(response).to render_template(:new)
      end

      it 'displays a message' do
        action.call
        expect(flash[:notice].first)
          .to match(/Please login to your existing (.*) account to connect it with your (.*) login./)
      end
    end

    context 'with an authorization' do
      let(:saml_uid) { SecureRandom.uuid }
      let(:authorization_user) { nil }

      before do
        session[:saml_uid] = saml_uid
        create(:'account_service/authorization', provider: 'saml', uid: saml_uid, user: authorization_user)
      end

      it 'renders the authorization connection template' do
        action.call
        expect(response).to render_template(:auth_connect)
      end

      context 'when the authorization is already connected to an account' do
        # When there is an active not-anonymous session, a redirect would already have happened.
        # If the authorization is already connected to an account, this might be a forgery attempt.
        let(:authorization_user) { create(:'account_service/user') }

        it 'renders the login form' do
          action.call
          expect(response).to render_template(:new)
        end
      end

      context 'when the unconnected authorization was not created during this session' do
        # The authorization was created in another session, so this may be a forgery attempt.
        before do
          session.clear
        end

        it 'renders the login form' do
          action.call
          expect(response).to render_template(:new)
        end
      end
    end

    context 'when logged in' do
      before { sign_in }

      it 'redirects to dashboard' do
        action.call
        expect(response).to redirect_to dashboard_url
      end

      context 'with redirect_url' do
        let(:params) { {**super(), redirect_url: '/oauth/authorize'} }

        it 'redirects to URL' do
          action.call
          expect(response).to redirect_to '/oauth/authorize'
        end
      end
    end
  end

  describe '#create' do
    subject(:action) { -> { post :create, params: } }

    let(:params) { {} }

    context 'with valid credentials' do
      let(:user) { create(:'account_service/user', password: valid_password) }
      let(:params) { {login: {email: valid_email, password: valid_password}} }

      before { user.primary_email.update!(address: valid_email) }

      it 'creates a session for the user' do
        expect { action.call }.to change { user.sessions.count }.by(1)
        expect(user.sessions.exists?(session[:id])).to be(true)
      end

      it 'redirects to dashboard' do
        action.call
        expect(response).to redirect_to dashboard_path
      end

      context 'with connect_auth_id' do
        let(:authorization) { create(:'account_service/authorization', provider: 'saml', user: nil, info: authorization_info) }
        let(:authorization_info) { {} }
        let(:connect_auth_id) { authorization.id }
        let(:params) { {login: {email: valid_email, password: valid_password, connect_auth_id:}} }

        it 'connects the authorization to the signed-in account' do
          expect { action.call }.to change { authorization.reload.user }.from(nil).to(user)
        end

        it 'redirects to dashboard' do
          action.call
          expect(response).to redirect_to dashboard_path
        end

        it 'displays a success message' do
          action.call
          expect(flash[:success].first).to match(/You can login to (.*) using your (.*) account from now./)
        end

        context 'when the authorization email belongs to another account' do
          let(:old_user) { create(:'account_service/user') }
          let(:authorization_info) { {email: old_user.email} }

          it 'leaves the authorization disconnected' do
            expect { action.call }.not_to change { authorization.reload.user_id }.from(nil)
          end

          it 'redirects to dashboard' do
            action.call
            expect(response).to redirect_to dashboard_path
          end

          it 'displays an error message' do
            action.call
            expect(flash[:error]).to include I18n.t(:'flash.error.enterprise_login_already_assigned',
              site_name: Xikolo.config.site_name)
          end
        end
      end

      context 'with redirect_url' do
        let(:login) { {email: valid_email, password: valid_password, redirect_url: profile_path} }
        let(:params) { {login:} }

        it 'redirects to profile' do
          action.call
          expect(response).to redirect_to profile_path
        end

        context 'with invalid redirect URL' do
          let(:login) do
            super().merge redirect_url: 'abch::45eeff383//334^^#abc'
          end

          it 'redirects to dashboard' do
            action.call
            expect(response).to redirect_to dashboard_path
          end
        end

        context 'with external redirect URL (1)' do
          let(:login) do
            super().merge redirect_url: 'https://google.com/img?q=abc#anchor'
          end

          it 'redirects to dashboard' do
            action.call
            expect(response).to redirect_to dashboard_path
          end
        end

        context 'with external redirect URL (2)' do
          let(:login) do
            super().merge redirect_url: 'https://test.host:80/dashboard/profile'
          end

          it 'redirects to profile' do
            action.call
            expect(response).to redirect_to profile_path
          end
        end
      end
    end

    context 'with invalid credentials' do
      let(:params) { {login: {email: 'no_user@example.de', password: valid_password}} }

      it 'does not create a session' do
        expect { action.call }.not_to change(AccountService::Session, :count)
      end

      it 'displays an error message' do
        action.call
        expect(flash[:error].first).to eq I18n.t(:'flash.error.invalid_credentials')
      end

      it 'redirects to login page' do
        action.call
        expect(response).to redirect_to 'http://test.host/sessions/new'
      end

      context 'with redirect_url' do
        let(:params) { {login: {email: 'no_user@example.de', password: valid_password, redirect_url: profile_path}} }

        it 'stores the dashboard location as redirect target' do
          action.call
          jar = ActionDispatch::Cookies::CookieJar.build(request, cookies.to_hash)
          expect(jar.signed['stored_location']).to eq '/dashboard/profile'
        end

        it 'redirects to profile' do
          action.call
          expect(response).to redirect_to 'http://test.host/sessions/new'
        end

        it 'displays an error message' do
          action.call
          expect(flash[:error].first).to eq I18n.t(:'flash.error.invalid_credentials')
        end
      end

      context 'with external login page configured' do
        before do
          xi_config <<~YML
            portal_mode:
              external_login:
                enabled: true
                url: https://customer.example.com/login
          YML
        end

        it 'redirects to the external login page' do
          action.call
          expect(response).to redirect_to 'https://customer.example.com/login'
        end
      end
    end

    context 'when the stored password hash is invalid' do
      let(:user) { create(:'account_service/user') }
      let(:params) { {login: {email: user.email, password: valid_password}} }

      before { user.update!(password_digest: 'invalid hash') }

      it 'displays an error message' do
        action.call
        expect(flash[:error].first).to eq I18n.t(:'flash.error.invalid_digest', url: new_account_reset_path)
      end

      it 'redirects to login page' do
        action.call
        expect(response).to redirect_to 'http://test.host/sessions/new'
      end
    end

    context 'when the user has not confirmed their email' do
      let(:user) { create(:'account_service/user', :unconfirmed, password: valid_password) }
      let(:params) { {login: {email: user.primary_email.address, password: valid_password}} }

      it 'displays an error message' do
        action.call
        flash[:error].first.tap do |msg|
          expect(msg).to include 'This e-mail address has not been confirmed yet.'
          expect(msg).to include 'Please check your inbox for an e-mail received after the registration process.'

          # Includes link to request new confirmation email
          # The `request` query parameter is a time-dependent signed blob
          expect(msg).to match %r{href='/account/confirm/new\?request=[\w%-]*'}
        end
      end

      it 'redirects to login page' do
        action.call
        expect(response).to redirect_to 'http://test.host/sessions/new'
      end
    end

    context 'with incomplete parameters' do
      let(:params) do
        {
          login: {
            password: valid_password,
          },
        }
      end

      it 'displays an error message' do
        action.call

        expect(flash[:error].first).to eq 'Something broke while we tried to log you in. Please try again later or contact the helpdesk.'
      end
    end

    context 'with a deleted authorization to connect' do
      let(:params) { {login: {authorization: SecureRandom.uuid, autocreate: true}} }

      it 'redirects to the login page' do
        action.call
        expect(response).to redirect_to new_session_path
      end

      it 'displays an error message' do
        action.call
        expect(flash[:error].first).to eq I18n.t(:'flash.error.generic')
      end
    end
  end

  describe '#destroy' do
    subject(:action) { -> { delete :destroy, params: {id: session_id} } }

    let(:session_id) { session[:id] }

    shared_examples 'a destroyed session' do |slo = false|
      let(:redirect_url) { slo ? "#{auth_path(session[:saml_provider])}/spslo" : root_url }
      let(:user) { create(:'account_service/user') }

      before do
        sign_in(user:)
        redirect_url
      end

      it 'redirects the user' do
        action.call
        expect(response).to redirect_to redirect_url
      end

      it 'displays a message' do
        action.call
        expect(flash[:notice].first).to eq I18n.t(:'flash.success.logged_out')
      end

      it 'destroys the session' do
        expect { action.call }.to change { user.sessions.count }.to(0)
      end
    end

    it_behaves_like 'a destroyed session'

    context 'when the user was logged in via SAML' do
      context 'without SLO support' do
        before do
          session.merge!(saml_provider: 'test_saml', saml_uid: 'A987654321', saml_session_index: 'A456789')
        end

        it 'clears the SAML session' do
          # Clear the session twice,
          # the first time to clear everything except the SAML session
          # the second time to clear the SAML session because SLO is not supported
          expect(session).to receive(:clear).twice.and_call_original
          action.call
          expect(session).to match hash_excluding saml_session_index: 'A456789'
        end

        it_behaves_like 'a destroyed session'
      end

      context 'with SLO support' do
        before do
          session.merge!(saml_provider: 'test_saml_with_slo', saml_uid: 'A987654321', saml_session_index: 'A456789')
        end

        it 'clears the SAML session' do
          # When clearing the session once, the SAML session is preserved
          expect(session).to receive(:clear).once.and_call_original
          action.call
          expect(session).to match hash_including saml_session_index: 'A456789'
        end

        it_behaves_like 'a destroyed session', true
      end
    end
  end

  describe '#authorization_callback' do
    subject(:action) { -> { get :authorization_callback, params: } }

    let(:params) { {provider: 'saml'} }
    let(:auth) do
      {
        provider: 'saml',
        uid: 'A12345',
        credentials: {
          token: 'abc',
          secret: '123',
        },
        info: {},
        extra: {},
      }
    end

    let(:user) { create(:'account_service/user') }

    before { request.env['omniauth.auth'] = auth }

    context 'when the authorization is already connected' do
      before { create(:'account_service/authorization', provider: 'saml', uid: auth[:uid], user:) }

      it 'redirects to the dashboard and creates a session' do
        expect { action.call }.to change { user.sessions.count }.by(1)
        expect(response).to redirect_to dashboard_path
      end

      context 'with a stored redirect' do
        before { cookies.signed['stored_location'] = '/abc' }

        it 'redirects to the stored location' do
          expect(action.call).to redirect_to('/abc')
        end
      end
    end

    context 'when a connected authorization reports an email belonging to another account' do
      let(:other_user) { create(:'account_service/user') }
      let(:auth) { super().merge(info: {email: other_user.email}) }

      before { create(:'account_service/authorization', provider: 'saml', uid: auth[:uid], user:) }

      it 'returns to the login page with an error' do
        expect { action.call }.not_to change(AccountService::Session, :count)
        expect(response).to redirect_to new_session_url
        expect(flash[:error]).to include I18n.t(:'flash.error.generic')
      end
    end

    context 'when the authorization email matches an existing account' do
      let(:auth) { super().merge(info: {email: user.email}) }

      it 'connects the authorization and signs in' do
        expect { action.call }.to change { user.sessions.count }.by(1)
        expect(user.authorizations.sole.uid).to eq(auth[:uid])
        expect(response).to redirect_to dashboard_path
        expect(flash[:success].first).to match(/You can login to (.*) using your (.*) account from now./)
      end
    end

    context 'when the authorization does not belong to an existing account' do
      it 'redirects to the login page' do
        action.call

        expect(response).to redirect_to new_session_url
        expect(AccountService::Authorization.find_by!(uid: auth[:uid]).user).to be_nil
      end

      context 'when the user is already signed in' do
        before { sign_in(user:) }

        it 'connects the authorization to the current user and redirects to the profile' do
          action.call

          expect(user.authorizations.sole.uid).to eq(auth[:uid])
          expect(response).to redirect_to profile_path
          expect(flash[:success].first).to match(/You can login to (.*) using your (.*) account from now./)
        end

        context 'with a stored redirect' do
          before { cookies.signed['stored_location'] = '/abc' }

          it 'redirects to the stored location' do
            expect(action.call).to redirect_to('/abc')
          end
        end

        context 'when the authorization email belongs to an unconfirmed account' do
          let(:other_user) { create(:'account_service/user', :unconfirmed) }
          let(:auth) { super().merge(info: {email: other_user.primary_email.address}) }

          it 'leaves the authorization disconnected and reports the email conflict' do
            action.call

            expect(AccountService::Authorization.find_by!(uid: auth[:uid]).user).to be_nil
            expect(response).to redirect_to dashboard_path
            expect(flash[:error]).to include I18n.t(:'flash.error.enterprise_login_already_assigned',
              site_name: Xikolo.config.site_name)
          end
        end
      end
    end
  end
end
