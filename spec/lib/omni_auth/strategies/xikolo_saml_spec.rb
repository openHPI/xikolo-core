# frozen_string_literal: true

require 'spec_helper'
require 'omniauth/strategies/xikolo_saml'

describe OmniAuth::Strategies::XikoloSAML do
  subject(:logout) { described_class.default_options[:idp_slo_session_destroy].call(env, browser_session) }

  let(:env) { {'rack.session' => rack_session} }
  let(:rack_session) { instance_double(ActionDispatch::Request::Session, options: {}) }
  let(:browser_session) { {'id' => session_id, 'saml_uid' => 'saml-user'} }
  let(:session_id) { application_session.id }
  let(:application_session) { create(:'account_service/session') }

  it 'revokes the application session and clears the browser session' do
    other_session = create(:'account_service/session')

    expect { logout }
      .to change { AccountService::Session.exists?(application_session.id) }.from(true).to(false)

    expect(other_session.reload).to be_persisted
    expect(browser_session).to be_empty
  end

  it 'allows the cleared cookie to be sent with the logout response' do
    logout

    expect(rack_session.options).to include(secure: true, same_site: :none)
  end

  context 'when the application session has already been deleted' do
    let(:session_id) { SecureRandom.uuid }

    it 'clears the browser session' do
      logout

      expect(browser_session).to be_empty
    end
  end

  context 'when the cookie contains no application session ID' do
    let(:browser_session) { {'saml_uid' => 'saml-user'} }

    it 'clears the browser session' do
      logout

      expect(browser_session).to be_empty
    end
  end

  context 'when the application session is anonymous' do
    let(:session_id) { 'anonymous' }

    it 'clears the browser session' do
      logout

      expect(browser_session).to be_empty
    end
  end
end
