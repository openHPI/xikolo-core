# frozen_string_literal: true

##
# Shared behavior of the pages that list courses, such as the course list and
# the channel pages: filtering, sorting, grouping into categories, and loading
# further pages of courses.
#
module CourseListing
  extend ActiveSupport::Concern

  PER_PAGE = 12

  Category = Struct.new(:title, :courses, :callout)
  private_constant :Category

  included do
    helper_method :course_card_layout
  end

  def course_card_layout
    params[:layout] == 'list' ? :list : :grid
  end

  private

  def filter_courses(courses)
    CourseService::Cluster.ids.each do |cluster|
      courses = courses.by_classifier(cluster, params[cluster]) if params[cluster].present?
    end

    if params[:lang].present?
      courses = courses.where(lang: params[:lang])
    end

    if CourseService::Course.course_formats.key?(params[:course_format])
      courses = courses.where(course_format: params[:course_format])
    end

    if params[:q].present?
      courses = courses.search_by_text(params[:q])
    end

    courses
  end

  def next_page_requested?
    request.xhr? && params[:page].present?
  end

  # Render the next page of the self-paced or combined Popular list.
  def render_next_page(scope)
    courses = courses_page(scope, page: params[:page])

    response.set_header('X-Current-Page', courses.current_page.to_s)
    response.set_header('X-Total-Pages', courses.total_pages.to_s)

    render partial: 'home/courses/courses', locals: {courses:, enrollments: @enrollments}
  end

  def categorize(scope)
    categories = if popular_sort?
                   [Category.new(nil, courses_page(scope, page: 1))]
                 else
                   [current_courses(scope), upcoming_courses(scope), self_paced_courses(scope)]
                 end

    # Only display categories that have courses to show.
    # NOTE: We call load to prevent additional queries (for existence) before
    # later loading the actual records when displaying them.
    categories.reject {|category| category.courses.load.empty? }
  end

  def current_courses(scope)
    Category.new(t(:'course.courses.index.current'), scope.current)
  end

  def upcoming_courses(scope)
    Category.new(t(:'course.courses.index.upcoming'), scope.upcoming)
  end

  def self_paced_courses(scope)
    Category.new(t(:'course.courses.index.archive'), courses_page(scope, page: 1))
  end

  def courses_page(scope, page:)
    scope = scope.self_paced unless popular_sort?
    scope.paginate(page:, per_page: PER_PAGE)
  end

  def popular_sort?
    params[:sort] == 'popular'
  end

  # Load evaluated enrollments once for completion badges.
  def enrollments_hash(courses)
    return {} if current_user.anonymous?

    CourseService::Enrollment.active.with_evaluation
      .where(user_id: current_user.id)
      .where(course_id: courses.select(:id))
      .index_by(&:course_id)
  end
end
