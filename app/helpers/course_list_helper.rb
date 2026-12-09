# frozen_string_literal: true

module CourseListHelper
  # Lays out the course cards of a category for the learner's chosen layout.
  def course_list_classes
    if course_card_layout == :list
      'grid grid-cols-1 gap-8 sm:gap-4'
    else
      'grid grid-cols-1 gap-8 md:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4'
    end
  end
end
