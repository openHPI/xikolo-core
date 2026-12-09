# frozen_string_literal: true

class Home::ChannelsController < Abstract::FrontendController
  include CourseListing

  before_action :ensure_canonical_channel_url, only: %i[show]

  def show
    @channel = Home::ChannelPresenter.new(channel_resource)
    set_meta_tags @channel.meta_tags

    courses = Catalog::Course.released
      .for_channel_list(channel_resource)
      .for_user(current_user)
    courses = filter_courses(courses)

    @enrollments = enrollments_hash(courses)
    listed_courses = courses.in_listing_sections
    courses = listed_courses.by_popularity if popular_sort?

    return render_next_page(courses) if next_page_requested?

    @categories = categorize courses

    @course_list = Home::CourseListPresenter.new listed_courses
  end

  private

  def channel_resource
    @channel_resource ||= begin
      CourseService::Channel.by_identifier(params[:id]).take!
    rescue ActiveRecord::RecordNotFound
      raise Status::NotFound
    end
  end

  def ensure_canonical_channel_url
    # Check if we're at the canonical URL, means the parameter is
    # the correct written channel code.
    return if channel_resource.code == params[:id]

    redirect_to channel_url(channel_resource.code), status: :see_other
  end
end
