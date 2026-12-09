# frozen_string_literal: true

module Home
  module Course
    class FilterBar < ApplicationComponent
      include Home::SharedCourseFilters

      def initialize(user: nil, results_count: nil, layout: :grid)
        @user = user
        @results_count = results_count
        @layout = layout
      end

      private

      def filters
        return [] if selected_format == 'shorts'

        @filters ||= [
          channel_filter,
          language_filter,
          *cluster_filters,
        ].compact
      end

      def available_formats
        @available_formats ||= begin
          courses = ::Catalog::Course.released.for_global_list
          formats = course_formats(courses)
          formats << 'shorts' if ::CourseService::Short.active.with_video.for_courses(courses.for_user(@user)).exists?
          formats
        end
      end

      def selectable_formats
        [*super, 'shorts']
      end

      def filter_path(query = {})
        if query[:course_format] == 'shorts' || selected_format == 'shorts'
          query = query.slice('q', 'layout', :course_format)
        end

        courses_path(params: query)
      end

      def channel_filter
        channels = ::CourseService::Channel.where(public: true, affiliated: false, archived: false)
          .to_h {|channel| [channel.title, channel.code] }

        return if channels.empty?

        Global::FilterBar::Filter.new(:channel, t(:'course.courses.index.filter.channel'), channels,
          selected: params[:channel])
      end
    end
  end
end
