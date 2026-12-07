# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'CourseSubscriptions', type: :request do
  let(:course) { create(:course) }
  let(:user) { create(:'account_service/user') }
  let(:subscriptions) { PinboardService::CourseSubscription.where(course_id: course.id, user_id: user.id) }
  let(:return_path) { course_pinboard_index_path(course_id: course.id) }
  let(:headers) { {'HTTP_REFERER' => return_path} }

  before { sign_in(user:) }

  describe 'POST /course_subscriptions' do
    subject(:subscribe) { post course_subscriptions_path, params: {course_id: course.id}, headers: }

    it 'creates a subscription and redirects back' do
      expect { subscribe }.to change(subscriptions, :count).from(0).to(1)

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to return_path
    end

    context 'when the learner already has a subscription' do
      before { subscriptions.create! }

      it 'redirects back without creating a duplicate' do
        expect { subscribe }.not_to change(subscriptions, :count)

        expect(response).to redirect_to return_path
      end
    end
  end

  describe 'DELETE /course_subscriptions/:id' do
    let(:subscription) { subscriptions.create! }

    it 'destroys the subscription and redirects back' do
      subscription_id = subscription.id

      expect do
        delete course_subscription_path(subscription_id), params: {course_id: course.id}, headers:
      end.to change(subscriptions, :count).from(1).to(0)

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to return_path
    end

    it 'raises an error when the subscription is missing' do
      expect do
        delete course_subscription_path(SecureRandom.uuid), params: {course_id: course.id}, headers:
      end.to raise_error(Restify::NotFound)
    end
  end
end
