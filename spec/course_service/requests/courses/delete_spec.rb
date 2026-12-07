# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Delete', type: :request do
  subject(:action) { api.rel(:course).delete({id: course.id}).value! }

  let(:api) { restify_with_headers(course_service.root_url).get.value! }
  let(:orig_course_code) { 'the-course-code' }
  let(:course) { create(:'course_service/course', course_code: orig_course_code) }

  it 'responds with 204 No Content' do
    expect(action.response.status).to eq :no_content
  end

  context 'when a course group has already been removed' do
    before { AccountService::Group.find_by!(name: "course.#{course.course_code}.admins").destroy! }

    it 'responds with 204 No Content' do
      expect(action.response.status).to eq :no_content
    end
  end
end
