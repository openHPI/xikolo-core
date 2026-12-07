# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Prevent brute force login attempts', type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:remote_ip) { '1.2.3.4' }

  def login_request(email:, password: 'secret123')
    post '/sessions',
      params: {login: {email:, password:}},
      headers: {'REMOTE_ADDR' => remote_ip},
      env: {'action_dispatch.remote_ip' => remote_ip}
  end

  before do
    allow(Rack::Attack.cache).to receive(:store).and_return(ActiveSupport::Cache::MemoryStore.new)

    travel_to(Time.zone.at(0))
  end

  context 'with failed login attempts' do
    it 'blocks after 15th failed login attempt' do
      # First window
      10.times do
        login_request(email: 'p3k@example.de')
        expect(response).to have_http_status(:found)
      end

      # Move safely into next Rack::Attack window
      travel 61.seconds

      # Continue attempts
      5.times do
        login_request(email: 'p3k@example.de')
        expect(response).to have_http_status(:found)
      end

      # This should now be blocked
      login_request(email: 'p3k@example.de')

      expect(response).to have_http_status(:service_unavailable)
      expect(response.body).to eq 'Blocked due to too many login attempts.'

      # Ensure other routes are not blocked
      get '/'
      expect(response).to have_http_status :ok
    end
  end

  context 'with successful logins' do
    let(:user) { create(:'account_service/user') }

    it 'does not block after 15th successful login' do
      10.times do
        login_request(email: user.email)
        expect(response).to have_http_status(:see_other)
      end

      travel 61.seconds

      6.times do
        login_request(email: user.email)
        expect(response).to have_http_status(:see_other)
      end
    end
  end
end
