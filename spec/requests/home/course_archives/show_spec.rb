# frozen_string_literal: true

require 'spec_helper'

describe 'Home: Course archive', type: :request do
  let(:page) { Capybara.string(response.body) }

  it 'shows released archive courses to guests regardless of their dates' do
    archive_course = create(:course, title: 'Undated archive course', placement: %w[Archive],
      start_date: nil, end_date: nil)
    dual_placement_course = create(:course, title: 'Dual placement course', placement: %w[Open4All Archive])
    catalog_only_course = create(:course)
    unplaced_course = create(:course, placement: [])
    draft_course = create(:course, placement: %w[Archive], published: false)
    deleted_course = create(:course, :deleted, placement: %w[Archive])
    restricted_course = create(:course, placement: %w[Archive], groups: %w[xikolo.partners])

    get '/course-archive'
    content = page.find('.wrapper')

    expect(response).to have_http_status :ok
    expect(content).to have_css('h1', text: 'Course archive')
    expect(content).to have_link(archive_course.title, href: course_path(archive_course.course_code))
    expect(content).to have_link(dual_placement_course.title, href: course_path(dual_placement_course.course_code))
    expect(content).to have_no_link(href: course_path(catalog_only_course.course_code))
    expect(content).to have_no_link(href: course_path(unplaced_course.course_code))
    expect(content).to have_no_link(href: course_path(draft_course.course_code))
    expect(content).to have_no_link(href: course_path(deleted_course.course_code))
    expect(content).to have_no_link(href: course_path(restricted_course.course_code))
  end

  it 'narrows the archive results and offers a link back to the full archive' do
    matching_course = create(:course, title: 'Archived databases', placement: %w[Archive])
    other_course = create(:course, title: 'Archived networks', placement: %w[Archive])
    catalog_course = create(:course, title: 'Catalog databases')
    [matching_course, other_course, catalog_course].each(&:update_search_index)

    get '/course-archive', params: {q: 'databases'}

    expect(page).to have_field 'Search', with: 'databases'
    expect(page).to have_link matching_course.title
    expect(page).to have_no_link other_course.title
    expect(page).to have_no_link catalog_course.title
    expect(page).to have_link 'Reset all filters', href: course_archive_path

    get page.find_link('Reset all filters')[:href]
    reset_page = Capybara.string(response.body)

    expect(reset_page).to have_field 'Search', with: ''
    expect(reset_page).to have_link matching_course.title
    expect(reset_page).to have_link other_course.title
  end

  it 'allows enrolled learners to see their restricted archive course' do
    user = create(:'account_service/user')
    sign_in(user:)
    enrolled = create(:course, placement: %w[Archive], groups: %w[xikolo.partners])
    restricted = create(:course, placement: %w[Archive], groups: %w[xikolo.partners])
    catalog_only = create(:course)
    create(:enrollment, course: enrolled, user_id: user.id)
    create(:enrollment, course: catalog_only, user_id: user.id)

    get '/course-archive'

    expect(page).to have_link enrolled.title
    expect(page).to have_no_link restricted.title
    expect(page).to have_no_link catalog_only.title
  end

  it 'shows an empty state when the search has no matches' do
    course = create(:course, title: 'Archived databases', placement: %w[Archive])
    course.update_search_index

    get '/course-archive', params: {q: 'astronomy'}

    expect(page).to have_text 'No courses match your search.'
    expect(page).to have_no_link course.title
    expect(page).to have_link 'Reset all filters', href: course_archive_path
  end
end
