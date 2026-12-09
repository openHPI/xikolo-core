# frozen_string_literal: true

module Maintenance
  class RecalculateProgressTask < MaintenanceTasks::Task
    attribute :from, :date
    attribute :to, :date
    validates :from, :to, presence: true

    def collection
      CourseService::Visit.includes(:user, item: :section).where(created_at: from..to)
    end

    def process(element)
      CourseService::LearningEvaluation::UpdateSectionProgressJob.perform_now(
        element.item.section,
        element.user
      )
    end
  end
end
