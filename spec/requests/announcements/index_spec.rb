# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Posts: Index', type: :request do
  subject(:get_posts) { get '/news' }

  before do
    create_post('Public announcement', publish_at: 2.days.ago)
    create_post('Restricted announcement', publish_at: 2.days.ago, audience: 'xikolo.affiliated')
    create_post('Scheduled announcement', publish_at: 2.days.from_now)
  end

  def create_post(title, **attributes)
    news = create(:'news_service/news', :global, translations: false, **attributes)
    news.translations.create!(locale: 'en', title:, text: title)
  end

  context 'for an anonymous user' do
    it 'shows only the published public announcement' do
      get_posts

      expect(response).to be_successful
      expect(response.body).to include('Public announcement')
      expect(response.body).not_to include('Restricted announcement', 'Scheduled announcement')
    end
  end

  context 'for a logged-in user' do
    let(:user) { create(:'account_service/user') }

    before do
      group = create(:'account_service/group', name: 'xikolo.affiliated')
      create(:'account_service/membership', group:, user:)
      sign_in(user:)
    end

    it 'also shows published announcements for their group' do
      get_posts

      expect(response).to be_successful
      expect(response.body).to include('Public announcement', 'Restricted announcement')
      expect(response.body).not_to include('Scheduled announcement')
    end
  end

  context 'for an administrator' do
    before { sign_in(user: create(:'account_service/user', :admin)) }

    it 'shows public, restricted, and scheduled announcements' do
      get_posts

      expect(response).to be_successful
      expect(response.body).to include('Public announcement', 'Restricted announcement', 'Scheduled announcement')
    end
  end
end
