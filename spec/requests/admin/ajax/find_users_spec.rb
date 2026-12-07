# frozen_string_literal: true

require 'spec_helper'

describe 'Admin: Ajax: Users: Index', type: :request do
  let(:find_users) { get '/admin/find_users', params:, headers: }
  let(:headers) { {'X-Requested-With': 'XMLHttpRequest'} }
  let(:params) { {q: 'Jane Doe'} }
  let(:json) { response.parsed_body }

  let(:user) do
    create(:'account_service/user', full_name: 'Jane Doe', display_name: 'Jane Doe')
  end

  context 'as an AJAX request' do
    it 'lists users matching the query' do
      sign_in(user: create('account_service/user', :gdpr_admin))
      expected = {'id' => user.id, 'text' => "Jane Doe (#{user.email})"}

      find_users

      expect(json).to contain_exactly(expected)
    end
  end

  context 'without permissions' do
    it 'responds with 403 Forbidden' do
      sign_in
      find_users
      expect(response).to have_http_status :forbidden
    end
  end

  context 'for anonymous users' do
    let(:headers) { {'X-Requested-With': 'XMLHttpRequest'} }

    it 'responds with 403 Forbidden' do
      find_users
      expect(response).to have_http_status :forbidden
    end
  end

  context 'as an HTTP request' do
    let(:headers) { {} }

    it 'does not respond with HTML' do
      expect { find_users }.to raise_error ActionController::RoutingError
    end
  end
end
