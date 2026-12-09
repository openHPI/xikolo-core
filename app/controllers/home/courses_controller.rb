# frozen_string_literal: true

class Home::CoursesController < Abstract::FrontendController
  include Interruptible
  include CourseListing

  def index
    set_page_title t(:'header.meta_tags.courses.title')

    courses = Catalog::Course.released.for_global_list.for_user(current_user)

    if params[:course_format] == 'shorts'
      shorts = CourseService::Short.active.with_video.for_courses(courses)
      shorts = shorts.matching_title(params[:q], I18n.locale) if params[:q].present?
      signer = BunnySignedURL.new
      @shorts = shorts.map do |short|
        {id: short.id, thumbnail: signer.call(short.bunny_video_id)[:thumbnail]}
      end
      return
    end

    if params[:channel].present?
      channel = CourseService::Channel.by_identifier(params[:channel]).take
      courses = courses.joins(:channels).merge(CourseService::Channel.where(id: channel)) if channel
    end

    courses = filter_courses(courses)

    @enrollments = enrollments_hash(courses)
    listed_courses = courses.in_listing_sections
    courses = listed_courses.by_popularity if popular_sort?

    return render_next_page(courses) if next_page_requested?

    @categories = categorize courses

    @filtered_list = filtered_list?

    @featured_course = featured_course_from courses

    @course_list = Home::CourseListPresenter.new listed_courses
  end

  private

  def filtered_list?
    filters = CourseService::Cluster.ids + %w[channel lang course_format q]
    filters.any? { params[it].present? }
  end

  def featured_course_from(scope)
    return if popular_sort? || filtered_list?

    scope.by_classifier('course-list', 'Featured').take
  end
end
