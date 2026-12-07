# frozen_string_literal: true

class Course::SyllabusController < Abstract::FrontendController
  include Interruptible

  include CourseContextHelper

  inside_course
  helper_method :open_mode?

  before_action :load_section_nav

  def show
    if params['user_id'].present? && current_user.allowed?('course.course.teaching')
      user = Xikolo::Account::User.find params[:user_id]
      Acfs.run
    else
      user = current_user
    end

    @course = the_course
    @course_progress = CourseService::ProgressDecorator
      .decorate_collection(CourseService::Progresses.new(the_course, user.id).to_a)
      .map {|d| d.as_api_v1(nil) }

    # The item the course resumes at: the last visited one, or the first one to start with
    @current_item = Item::FindCurrent.call(course: the_course, user_id: user.id)
    @quiz_list = Course::QuizListPresenter.new(the_course, user.id, @course_progress,
      current_item_id: @current_item&.id)

    set_page_title the_course.title, t(:'courses.nav.syllabus')
  end

  def open_mode?
    return false unless current_user.feature?('open_mode')
    return false if the_course.invite_only || the_course.hidden?

    previewable_items.any?
  end

  private

  def auth_context
    the_course.context_id
  end

  def check_course_eligibility
    # inside_course checks whether a user is allowed
    # to access course content. Since the syllabus
    # (overview) is also available in open_mode, we
    # need to overwrite this check here.

    # Open mode does not matter when the user is enrolled
    super if current_user.allowed?('course.content.access.available')

    super if !Xikolo.config.open_mode['enabled'] || !open_mode?
  end

  def previewable_items
    @previewable_items ||= the_course.items.open_mode
  end
end
