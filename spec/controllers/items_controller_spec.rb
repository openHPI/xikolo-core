# frozen_string_literal: true

require 'spec_helper'
require 'rspec/expectations'

describe ItemsController, type: :controller do
  let(:course) { create(:course, course_code: "course-#{SecureRandom.uuid}") }
  let(:section) { create(:section, course:) }
  let(:user) { create(:'account_service/user') }
  let(:permissions) { [] }

  before { sign_in(user:, permissions:) }

  describe 'GET #new' do
    subject { get :new, params: {course_id: course.id, section_id: section.id} }

    context 'as non admin' do
      it { is_expected.to have_http_status :see_other }
    end

    context 'via get with course.content.edit permissions' do
      let(:permissions) { %w[course.content.edit course.content.access] }

      it { is_expected.to have_http_status :ok }
    end
  end
end
