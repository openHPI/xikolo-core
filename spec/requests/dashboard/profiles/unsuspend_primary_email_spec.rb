# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Dashboard: Profile: Unsuspend Primary Email', type: :request do
  subject(:request) { get '/dashboard/profile/unsuspend_primary_email' }

  let(:user) { create(:'account_service/user') }

  before { sign_in(user:) }

  context 'with the profile feature flipper' do
    let(:features) { {'profile' => 'true'} }

    before { user.primary_email.suspend! }

    it 'redirects to the profile' do
      request
      expect(response).to redirect_to profile_path
    end

    it 'deletes the email suspension' do
      expect { request }.to change { user.features.exists?(name: 'primary_email_suspended') }.from(true).to(false)
    end
  end

  context 'without the profile feature flipper' do
    before do
      AccountService::Feature.where(name: 'profile').delete_all
    end

    it 'cannot be accessed' do
      expect { request }.to raise_error(AbstractController::ActionNotFound)
    end
  end
end
