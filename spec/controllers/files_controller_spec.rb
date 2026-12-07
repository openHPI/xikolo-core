# frozen_string_literal: true

require 'spec_helper'

describe FilesController, type: :controller do
  let(:user) { create(:'account_service/user') }

  describe 'GET avatar with 200 for custom user image' do
    subject(:request) { get :avatar, params: {id: user.id} }

    let(:user) { create(:'account_service/user', avatar_uri: 's3://xikolo-public/avatar/003.jpg') }

    before { sign_in(user:) }

    it 'redirects to avatar_url' do
      expect(request.status).to eq 302
      expect(request).to redirect_to "#{test_s3_host}/xikolo-public/avatar/003.jpg"
    end
  end

  describe 'GET avatar with no user image set file' do
    subject(:request) { get :avatar, params: {id: user.id} }

    before { sign_in(user:) }

    it 'redirects to local default image' do
      expect(request).to redirect_to %r{/assets/defaults/user_medium(?:-[0-9a-f]+)?\.png$}
    end
  end
end
