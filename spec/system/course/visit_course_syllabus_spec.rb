# frozen_string_literal: true

require 'spec_helper'

describe 'Course Syllabus', type: :system do
  let(:course) { create(:'course_service/course', :active) }
  let(:section) { create(:'course_service/section', course:) }
  let(:item_path) { course_item_path(course.course_code, UUID4.new(item.id).to_param) }

  context 'as an enrolled learner' do
    let(:user) { create(:'account_service/user') }
    let!(:item) do
      create(:'course_service/item', section:, title: 'Restricted Video', open_mode: false)
    end

    before do
      create(:'course_service/enrollment', course:, user:)
      user.groups << AccountService::Group.resolve(course.students_group_name)
      sign_in(user:)
    end

    it 'starts the current item from the syllabus' do
      visit course_overview_path(course.course_code)

      click_link(item.title, href: item_path)

      expect(page).to have_current_path(item_path)
      expect(page).to have_text(item.title)
    end
  end

  context 'as an anonymous user with open mode enabled' do
    let!(:item) do
      create(:'course_service/item', section:, title: 'Previewable Video', open_mode: true)
    end

    before do
      xi_config <<~YML
        open_mode:
          enabled: true
          default_value: true
      YML
    end

    it 'opens a previewable item from the syllabus' do
      visit course_overview_path(course.course_code)

      click_link(item.title, href: item_path)

      expect(page).to have_current_path(item_path)
      expect(page).to have_text(item.title)
    end
  end
end
