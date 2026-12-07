# frozen_string_literal: true

require 'spec_helper'

describe 'Admin: Ajax: Courses: Index', type: :request do
  let(:find_courses) { get '/admin/find_courses', params:, headers: }
  let(:headers) { {'X-Requested-With': 'XMLHttpRequest'} }
  let(:params) { {q: 'my-course'} }
  let(:json) { response.parsed_body }

  let(:course1) do
    create(:course, title: 'My course 1', course_code: 'my-course-1')
  end
  let(:course2) do
    create(:course, title: 'My course 2', course_code: 'my-course-2')
  end

  context 'as an AJAX request' do
    it 'lists all matched courses' do
      sign_in(user: create(:'account_service/user', :gdpr_admin))
      expected = [course1, course2].map {|course| {'id' => course.id, 'text' => "#{course.title} (#{course.course_code})"} }

      find_courses

      expect(json).to match_array(expected)
    end
  end

  context 'without permissions' do
    it 'responds with 403 Forbidden' do
      sign_in
      find_courses
      expect(response).to have_http_status :forbidden
    end
  end

  context 'for anonymous users' do
    it 'responds with 403 Forbidden' do
      find_courses
      expect(response).to have_http_status :forbidden
    end
  end

  context 'as an HTTP request' do
    let(:headers) { {} }

    it 'does not respond with HTML' do
      expect { find_courses }.to raise_error ActionController::RoutingError
    end
  end
end
