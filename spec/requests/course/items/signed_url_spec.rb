# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Items: Signed URL', type: :request do
  subject(:get_signed_url) { get "/learn/#{course.course_code}/items/#{item.id}/signed_url" }

  let(:course) { create(:course, course_code: 'example') }
  let(:section) { create(:section, course:, published: true) }
  let(:video) { create(:video, pip_stream: create(:stream, :bunny, provider_video_id: 'bunny-guid')) }
  let(:item) { create(:item, section:, content: video) }
  let(:user) { create(:'account_service/user') }

  before do
    sign_in(user:)
    role = create(:'account_service/role', permissions: %w[course.content.access.available])
    create(:'account_service/grant', principal: user, role:)
  end

  context 'with a bunny video item' do
    it 'redirects to a signed bunny playlist url' do
      get_signed_url

      expect(response).to have_http_status(:found)
      expect(response.location).to include '/bunny-guid/playlist.m3u8'
    end
  end

  context 'with a vimeo video item' do
    let(:video) { create(:video, pip_stream: create(:stream, :vimeo)) }

    it 'is not found' do
      expect { get_signed_url }.to raise_error(Status::NotFound)
    end
  end

  context 'with a non video item' do
    let(:item) { create(:item, :richtext, section:) }

    it 'is not found' do
      expect { get_signed_url }.to raise_error(Status::NotFound)
    end
  end

  context 'when the item belongs to a different course' do
    let(:other_course) { create(:course, course_code: 'other') }
    let(:other_section) { create(:section, course: other_course, published: true) }
    let(:item) { create(:item, section: other_section, content: video) }

    it 'is not found' do
      expect { get_signed_url }.to raise_error(Status::NotFound)
    end
  end

  context 'when the item belongs to a different course branch' do
    let(:fork) { create(:'course_service/fork', section:, course:) }

    before do
      create(:'account_service/membership', user:, group_id: fork.branches.first.group_id)
      item.node.move_to_child_of(fork.branches.second.node)
    end

    it 'does not issue a signed URL' do
      expect { get_signed_url }.to raise_error(Status::NotFound)
    end
  end
end
