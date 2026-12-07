# frozen_string_literal: true

require 'spec_helper'

describe Course::ProgressController, type: :controller do
  subject { response }

  let(:user) { create(:'account_service/user') }
  let(:other_user) { create(:'account_service/user') }
  let(:course) { create(:'course_service/course', :active, course_code:, id: course_id, title: 'Test Course') }
  let(:course_id) { '00000001-636e-4444-9999-000000000044' }
  let(:course_code) { 'the_course' }
  let(:action) { -> { get :show, params: {course_id:} } }

  before do
    course
  end

  describe 'show' do
    context 'as anonymous user' do
      before { action.call }

      it { is_expected.to redirect_to(course_url(course_code)) }

      it 'sets a flash error message' do
        expect(flash[:error]).to include 'Please log in to proceed.'
      end
    end

    context 'as logged in user without enrollment for current course' do
      before do
        sign_in user: user
        action.call
      end

      it { is_expected.to redirect_to(course_url(course_code)) }

      it 'sets a flash error message' do
        expect(flash[:error].first).to eq I18n.t(:'flash.error.not_enrolled')
      end
    end

    context 'as logged in and enrolled user' do
      render_views

      before do
        sign_in(user: user, permissions: ['course.content.access.available'])
      end

      it 'renders the empty progress page' do
        action.call
        expect(response).to have_http_status :ok
        expect(response.body).to include 'Progress | Test Course'
        expect(Capybara.string(response.body)).to have_no_css('[data-testid="item-card"]')
      end
    end

    context 'as course admin masquerading as another user, i.e. with different user ID' do
      render_views

      let(:action) do
        lambda do
          get :show, params: {course_id:, user_id: other_user.id}
        end
      end

      let(:section) { create(:'course_service/section', course:) }
      let!(:video) { create(:'course_service/item', section:, optional: true) }

      before do
        create(:enrollment, course:, user_id: other_user.id)
        create(:'course_service/visit', item: video, user_id: other_user.id)
        sign_in(user:, permissions: ['course.course.teaching', 'course.content.access.available'])
      end

      it 'resumes at the requested learner’s last visited item' do
        action.call

        expect(assigns(:current_item)).to eq(video)
      end

      it 'renders the progress page with a linked item' do
        action.call
        expect(response.body).to include 'My learning progress'

        video_id = short_uuid(video.id)
        expect(Capybara.string(response.body))
          .to have_css "a[data-testid='item-card'][href='/learn/#{course_code}/items/#{video_id}']", visible: :all
      end
    end

    context 'as no course admin and different user ID' do
      let(:params) do
        {course_id:, user_id: other_user.id}
      end

      let(:action) do
        -> { get :show, params: }
      end

      let(:section) { create(:'course_service/section', course:) }
      let!(:own_video) { create(:'course_service/item', section:) }
      let!(:other_video) { create(:'course_service/item', section:) }

      before do
        create(:enrollment, course:, user_id: user.id)
        create(:enrollment, course:, user_id: other_user.id)
        create(:'course_service/visit', item: own_video, user_id: user.id)
        create(:'course_service/visit', item: other_video, user_id: other_user.id)
        sign_in(user:, permissions: ['course.content.access.available'])
      end

      it 'resumes at the current user’s last visited item' do
        action.call

        expect(assigns(:current_item)).to eq(own_video)
      end
    end
  end
end
