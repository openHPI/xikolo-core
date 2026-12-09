# frozen_string_literal: true

module CourseService
  module LearningEvaluation
    class UpdateSectionProgressJob < ApplicationJob
      queue_as :default

      def perform(section, user)
        # Jobs enqueued before this change still contain UUIDs.
        if section.is_a?(String)
          section = Section.find_by(id: section)
          user = AccountService::User.find_by(id: user) if section
        end
        return unless section && user

        SectionProgress::Calculate.call(section, user)
      end
    end
  end
end
