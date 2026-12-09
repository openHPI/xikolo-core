# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'LearningEvaluation: Recalculations: Create', type: :request do
  subject(:recalculate) do
    post "/learn/#{course.course_code}/recalculations",
      params: {course_id: course.course_code}
  end

  let!(:course) { create(:course, progress_calculated_at: 70.minutes.ago, progress_stale_at: 20.minutes.ago) }
  let(:permissions) { %w[course.course.recalculate] }
  let(:user) { create(:'account_service/user') }

  before do
    sign_in(user:)
    role = create(:'account_service/role', permissions:)
    create(:'account_service/grant', principal: user, role:)
  end

  context 'with insufficient permissions for recalculation' do
    let(:permissions) { [] }

    it 'responds with 302 Found, i.e. redirects to root' do
      recalculate
      expect(response).to redirect_to :root
    end
  end

  context 'for a course with content tree' do
    before do
      course.node.update!(progress_stale_at: 20.minutes.ago)
    end

    it 'enqueues the recalculation' do
      expect { recalculate }.to have_enqueued_job(CourseService::LearningEvaluation::PersistForCourseJob).with(course.id)
      expect(response).to redirect_to "/learn/#{course.course_code}/sections"
      expect(flash[:success].first).to eq("The recalculation of learners' progresses for this course has been started.")
    end

    context 'with recalculation triggered within one hour' do
      let(:course) { create(:course, progress_calculated_at: 50.minutes.ago) }

      it 'does not re-trigger the calculation' do
        expect { recalculate }.not_to have_enqueued_job(CourseService::LearningEvaluation::PersistForCourseJob)
        expect(response).to redirect_to "/learn/#{course.course_code}/sections"
        expect(flash[:error].first).to include("The recalculation of learners' progresses for this course has been recently triggered. Please try again later.")
      end
    end
  end

  context 'for a legacy course' do
    let(:course) { create(:course_legacy, progress_stale_at: 20.minutes.ago) }

    it 'enqueues the recalculation' do
      expect { recalculate }.to have_enqueued_job(CourseService::LearningEvaluation::PersistForCourseJob).with(course.id)
      expect(response).to redirect_to "/learn/#{course.course_code}/sections"
      expect(flash[:success].first).to eq("The recalculation of learners' progresses for this course has been started.")
    end

    context 'with recalculation triggered within one hour' do
      let(:course) { create(:course_legacy, progress_calculated_at: 50.minutes.ago, progress_stale_at: 20.minutes.ago) }

      it 'does not re-trigger the calculation' do
        expect { recalculate }.not_to have_enqueued_job(CourseService::LearningEvaluation::PersistForCourseJob)
        expect(response).to redirect_to "/learn/#{course.course_code}/sections"
        expect(flash[:error].first).to include("The recalculation of learners' progresses for this course has been recently triggered. Please try again later.")
      end
    end
  end
end
