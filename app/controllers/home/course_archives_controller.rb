# frozen_string_literal: true

class Home::CourseArchivesController < Abstract::FrontendController
  def show
    set_page_title t(:'home.course_archive.title')

    @query = params.permit(:q)[:q].to_s.strip
    courses = Catalog::Course.released.for_archive_list.for_user(current_user)
    courses = courses.search_by_text(@query) if @query.present?

    @courses = courses.includes(:visual).order(:title, :id)
  end
end
