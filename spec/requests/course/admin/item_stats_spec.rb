# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Admin: Item statistics', type: :request do
  let(:course) { create(:course) }
  let(:section) { create(:section, course:) }
  let(:item) { create(:item, :lti_exercise, section:, max_dpoints: 100) }

  before { sign_in(user: create(:'account_service/user', :admin)) }

  it 'shows result statistics for the selected LTI item' do
    create(:'course_service/result', item:, dpoints: 100)

    get course_item_statistics_path(course_id: course.course_code, item_id: item.id)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.text).to include('1 perfect submissions with all points by 1 users')
    expect(response.parsed_body.at_css('#item-stats-select option[selected]').text).to include(item.title)
  end
end
