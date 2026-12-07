# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Admin: Dashboard: Show', type: :request do
  subject(:show_course_dashboard) do
    get "/learn/#{course.course_code}/dashboard"
  end

  let(:user) { create(:'account_service/user') }
  let(:authenticate) { true }
  let(:course) { create(:'course_service/course', end_date: 1.week.ago, records_released: true) }

  before { sign_in(user:) if authenticate }

  context 'as anonymous user' do
    let(:authenticate) { false }

    it 'redirects the user' do
      show_course_dashboard
      expect(response).to redirect_to course_url(course.course_code)
    end
  end

  context 'as logged in user' do
    it 'redirects the user' do
      show_course_dashboard
      expect(response).to redirect_to course_url(course.course_code)
    end

    context 'with permissions' do
      before do
        role = create(:'account_service/role', permissions: %w[course.dashboard.view course.content.access])
        create(:'account_service/grant', principal: user, role:)
      end

      it 'renders age distribution table' do
        show_course_dashboard
        expect(response).to render_template :show
        expect(response.body).to include 'Age Distribution'
      end

      it 'renders KPI cards and KPI score cards' do
        show_course_dashboard
        expect(response.body).to include 'Enrollments'
        expect(response.body).to include 'Activity'
        expect(response.body).to include 'Certificates'
        expect(response.body).to include 'Learning Items'
        expect(response.body).to include 'Forum'
      end

      it 'does not display the CoP details by default' do
        show_course_dashboard
        expect(response.body).to include 'Confirmations of Participation'
        expect(response.body).not_to include 'CoPs until course end'
        expect(response.body).not_to include 'CoPs after course end'
      end
    end
  end
end
