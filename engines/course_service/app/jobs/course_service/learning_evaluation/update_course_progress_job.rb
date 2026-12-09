# frozen_string_literal: true

module CourseService
  module LearningEvaluation
    class UpdateCourseProgressJob < ApplicationJob
      queue_as :default

      def perform(course, user)
        # Jobs enqueued before this change still contain UUIDs.
        if course.is_a?(String)
          course = Course.find_by(id: course)
          user = AccountService::User.find_by(id: user) if course
          return unless course && user
        end

        CourseProgress::Calculate.call(course.id, user.id)
      end
    end
  end
end
