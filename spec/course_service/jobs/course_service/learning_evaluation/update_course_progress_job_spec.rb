# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CourseService::LearningEvaluation::UpdateCourseProgressJob, type: :job do
  subject(:perform) do
    perform_enqueued_jobs do
      described_class.perform_later(course, user)
    end
  end

  let(:course) { create(:'course_service/course') }
  let(:user) { create(:'account_service/user') }

  describe '#perform' do
    it 'generates a course progress' do
      expect { perform }.to change(CourseService::CourseProgress, :count).from(0).to(1)
    end

    it 'handles jobs already queued with IDs' do
      expect do
        perform_enqueued_jobs { described_class.perform_later(course.id, user.id) }
      end.to change(CourseService::CourseProgress, :count).from(0).to(1)
    end

    it 'skips a previously queued job for a missing course' do
      expect do
        perform_enqueued_jobs { described_class.perform_later(SecureRandom.uuid, user.id) }
      end.not_to change(CourseService::CourseProgress, :count)
    end
  end
end
