# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Announcements: Index', type: :request do
  subject(:get_announcements) { get "/learn/#{course.course_code}/announcements" }

  let(:course) { create(:'course_service/course', :active, course_code: 'my-course') }
  let(:user) { create(:'account_service/user') }

  context 'for an anonymous user' do
    it 'redirects to the course page' do
      get_announcements
      expect(response).to redirect_to course_url(course.course_code)
    end
  end

  context 'for a logged-in user' do
    before { sign_in(user:) }

    context 'without an enrollment' do
      it 'redirects to the course page' do
        get_announcements
        expect(response).to redirect_to course_url(course.course_code)
      end
    end

    context 'with an enrollment' do
      let(:permissions) { %w[course.content.access.available] }

      before do
        create(:enrollment, course:, user_id: user.id)
        role = create(:'account_service/role', permissions:)
        create(:'account_service/grant', principal: user, role:)

        published = create(:'news_service/news', :published, course_id: course.id)
        published.translations.sole.update!(title: 'Published announcement')
        scheduled = create(:'news_service/news', course_id: course.id)
        scheduled.translations.sole.update!(title: 'Scheduled announcement')
      end

      it 'shows only published announcements' do
        get_announcements

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Published announcement')
        expect(response.body).not_to include('Scheduled announcement')
      end

      context 'with permission to see all announcements' do
        let(:permissions) { super() + %w[news.announcement.show] }

        it 'also shows the scheduled announcement' do
          get_announcements

          expect(response).to have_http_status(:ok)
          expect(response.body).to include('Published announcement', 'Scheduled announcement')
        end
      end
    end
  end
end
