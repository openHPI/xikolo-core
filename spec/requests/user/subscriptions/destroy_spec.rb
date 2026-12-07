# frozen_string_literal: true

require 'spec_helper'

describe 'Pinboard: Subscription: Destroy', type: :request do
  subject(:destroy_subscription) { post "/subscriptions/unsubscribe/#{question.id}" }

  let(:question) { create(:'pinboard_service/question', user_id: user.id) }
  let(:user) { create(:'account_service/user') }

  context 'as anonymous user' do
    it 'redirects to login page' do
      expect(destroy_subscription).to redirect_to 'http://www.example.com/sessions/new'
    end
  end

  context 'as logged in user' do
    it 'deletes the subscription' do
      sign_in(user:)
      subscription = create(:'pinboard_service/subscription', user_id: user.id, question:)

      expect { destroy_subscription }.to change { PinboardService::Subscription.exists?(subscription.id) }.from(true).to(false)
      expect(response).to redirect_to 'http://www.example.com/preferences'
      expect(request.flash[:success].first).to eq 'Succesfully unfollowed the topic.'
    end
  end
end
