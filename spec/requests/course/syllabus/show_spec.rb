# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Course: Syllabus: Show', type: :request do
  subject(:show_syllabus) { get course_overview_path(course.course_code) }

  let(:course) { create(:'course_service/course') }
  let(:section) { create(:'course_service/section', course:) }
  let(:video) { create(:'course_service/item', section:, title: 'The Video Item', open_mode: true) }
  let(:quiz) { create(:'course_service/item', :homework, section:, title: 'The Quiz Item', open_mode: false) }
  let(:user) { create(:'account_service/user') }
  let(:open_mode) { false }
  let(:page) { Capybara.string(response.body) }
  let(:video_path) { course_item_path(course.course_code, UUID4.new(video.id).to_param) }
  let(:quiz_path) { course_item_path(course.course_code, UUID4.new(quiz.id).to_param) }

  before do
    xi_config <<~YML
      open_mode:
        enabled: #{open_mode}
        default_value: #{open_mode}
    YML
  end

  shared_examples 'a syllabus for an enrolled learner' do
    before do
      create(:'course_service/enrollment', course:, user:)
      user.groups << AccountService::Group.resolve(course.students_group_name)
      create(:'course_service/visit', item: video, user:)
      quiz
    end

    it 'shows section progress and the current item' do
      show_syllabus

      expect(response).to have_http_status(:ok)
      current_section = page.find('details[open]', text: section.title)
      expect(current_section).to have_css('summary', text: '1/2')
      expect(current_section).to have_css('progress[aria-label="Completed content"][value="1"][max="2"]')
      expect(current_section).to have_css('a[aria-current="step"]', text: video.title)
      expect(current_section).to have_link(video.title, href: video_path)
      expect(current_section).to have_link(quiz.title, href: quiz_path)
    end
  end

  shared_examples 'an open-mode syllabus' do
    before do
      video
      quiz
    end

    it 'lists the section items and highlights the previewable video' do
      show_syllabus

      expect(response).to have_http_status(:ok)
      expect(page).to have_text("The listed learning units belong to the course #{course.title}")
      current_section = page.find('details[open]', text: section.title)
      expect(current_section).to have_css('a[aria-current="step"]', text: video.title)
      expect(current_section).to have_link(video.title, href: video_path)
      expect(current_section).to have_text(quiz.title)
    end

    it 'redirects when a learner tries to open the restricted quiz' do
      get quiz_path

      expect(response).to redirect_to(course_path(course.course_code))
    end
  end

  context 'as an anonymous user' do
    it 'redirects to the course page' do
      video

      show_syllabus

      expect(response).to redirect_to(course_path(course.course_code))
    end

    context 'with open mode enabled' do
      let(:open_mode) { true }

      it_behaves_like 'an open-mode syllabus'
    end
  end

  context 'as a logged-in user' do
    before { sign_in(user:) }

    it 'redirects to the course page without an enrollment' do
      video

      show_syllabus

      expect(response).to redirect_to(course_path(course.course_code))
    end

    it_behaves_like 'a syllabus for an enrolled learner'

    it 'shows the empty state for a course with a section but no items' do
      create(:'course_service/enrollment', course:, user:)
      user.groups << AccountService::Group.resolve(course.students_group_name)
      section

      show_syllabus

      expect(response).to have_http_status(:ok)
      expect(page).to have_text('There is no overview available for this course.')
    end

    context 'with open mode enabled' do
      let(:open_mode) { true }

      it_behaves_like 'an open-mode syllabus'
      it_behaves_like 'a syllabus for an enrolled learner'
    end
  end
end
