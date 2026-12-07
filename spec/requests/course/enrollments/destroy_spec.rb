# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Enrollments: Destroy', type: :request do
  subject(:action) do
    delete "/enrollments/#{enrollment.id}"
  end

  let(:user) { create(:'account_service/user') }
  let(:learner) { user }
  let(:enrollment) { create(:'course_service/enrollment', user: learner) }

  before { sign_in(user:) }

  it 'redirects to the dashboard' do
    action
    expect(response).to redirect_to dashboard_path
  end

  it 'archives the enrollment' do
    expect { action }.to change { enrollment.reload.deleted? }.from(false).to(true)
  end

  context 'for another user\'s enrollment' do
    let(:learner) { create(:'account_service/user') }

    it 'redirects to the homepage' do
      action
      expect(response).to redirect_to root_url
    end

    it 'does not delete the enrollment' do
      expect { action }.not_to change { enrollment.reload.deleted? }
    end
  end
end
