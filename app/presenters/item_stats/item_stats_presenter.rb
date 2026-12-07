# frozen_string_literal: true

module ItemStats
  class ItemStatsPresenter
    def self.for(item)
      case item.content_type
        when 'QuizService::Quiz'
          QuizItemStats.new item
        when 'Lti::Exercise'
          ResultItemStats.new item
        else
          UnknownItemStats.new item
      end
    end

    def self.nav_elements(course, selected_item = nil)
      course.items.course_order.preload(:section).map do |item|
        section_title = item.section.title.truncate(30)
        item_title = item.title.truncate(60)

        {
          title: "#{section_title} - #{item_title} (#{item.content_type.titleize})",
          url: Rails.application.routes.url_helpers
            .course_item_statistics_path(course_id: course.course_code, item_id: item.id),
          selected: item.id == selected_item&.id,
        }
      end
    end
  end
end
