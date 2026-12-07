# frozen_string_literal: true

module Home
  # Shared filter definitions and format tabs for the course and channel filter bars.
  module SharedCourseFilters
    private

    def language_filter
      course_languages = Xikolo.config.course_languages
      return if course_languages.count < 2

      LanguagePreferences.new(available_languages: course_languages, user: @user, request:)
        .for_filter(selected_language: params[:lang])
    end

    def sort_filter
      Global::FilterBar::Filter.new(
        :sort,
        t(:'course.courses.index.sort.label'),
        [[t(:'course.courses.index.sort.popular'), 'popular']],
        selected: selected_sort || '',
        blank_option: t(:'course.courses.index.sort.standard')
      )
    end

    def selected_sort
      params[:sort].presence_in(%w[popular])
    end

    def reset_path
      filter_path({sort: selected_sort}.compact)
    end

    # Only lists formats with at least one learning unit in the given scope.
    def course_formats(scope)
      ::CourseService::Course.course_formats.keys & scope.for_user(@user).distinct.pluck(:course_format)
    end

    def render_format_tabs
      return if available_formats.size < 2

      query = filter_query

      render Navigation::Tabs.new(label: t(:'course.courses.index.filter.format')) do |tabs|
        tabs.with_tab(href: filter_path(query), active: selected_format.nil?) { format_label(:all) }

        available_formats.each do |format|
          tabs.with_tab(href: filter_path(query.merge(course_format: format)), active: format == selected_format) do
            format_label(format)
          end
        end
      end
    end

    # Formats the controller applies as a filter, whether or not they get a tab.
    def selectable_formats
      ::CourseService::Course.course_formats.keys
    end

    def selected_format
      params[:course_format].presence_in(selectable_formats)
    end

    # Keeps the selected format when the search form is submitted.
    def hidden_fields
      {course_format: selected_format}.compact
    end

    def applied_format
      format_label(selected_format) if selected_format
    end

    def format_label(format)
      t(:"course.courses.index.formats.#{format}")
    end

    # Keep applied filters, including those whose controls are hidden.
    # The interface locale is already stored in the session.
    def filter_query
      request.query_parameters.except('page', 'course_format', 'locale').compact_blank
    end

    def cluster_filters
      ::CourseService::Cluster.all.map do |cluster|
        Global::FilterBar::Filter.new(
          cluster.id.to_sym,
          cluster.title,
          cluster.classifiers.to_h {|c| [c.localized_title, c.title] },
          selected: params[cluster.id],
          visible: cluster.visible
        )
        # sort non-visible clusters at the end
      end.sort_by {|cluster| [cluster.visible ? 0 : 1] }
    end
  end
end
