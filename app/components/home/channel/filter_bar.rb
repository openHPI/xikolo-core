# frozen_string_literal: true

module Home
  module Channel
    class FilterBar < ApplicationComponent
      include Home::SharedCourseFilters

      def initialize(user: nil, results_count: nil, layout: :grid)
        @user = user
        @results_count = results_count
        @layout = layout
      end

      private

      def filters
        @filters ||= [language_filter, *cluster_filters].compact
      end

      def available_formats
        @available_formats ||= course_formats(::Catalog::Course.released.for_channel_list(channel))
      end

      def filter_path(query = {})
        channel_path(params[:id], params: query, anchor: 'channel-courses')
      end

      def channel
        @channel ||= ::CourseService::Channel.by_identifier(params[:id]).take
      end
    end
  end
end
