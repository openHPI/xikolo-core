# frozen_string_literal: true

require 'spec_helper'

describe 'Go: Items', type: :request do
  let(:item) { create(:item) }

  it 'redirects a short item ID to its lesson' do
    get "/go/items/#{short_uuid(item.id)}"

    expect(response).to redirect_to course_item_path(course_id: item.course.course_code, id: short_uuid(item.id))
    expect(response).to have_http_status(:see_other)
  end

  it 'redirects to the item discussion when it has a tag' do
    tag = create(:'pinboard_service/video_item_tag', course_id: item.course_id, name: item.id)

    get "/go/items/#{item.id}/pinboard"

    expect(response).to redirect_to course_pinboard_index_path(course_id: item.course.course_code, tags: tag.id)
  end
end
