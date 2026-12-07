# frozen_string_literal: true

require 'spec_helper'

describe 'Quiz: Submissions: Show', type: :request do
  subject(:show) do
    get "/learn/the_course/items/#{item.id}/quiz_submission/#{submission_id}", params:
  end

  let(:params) { {} }
  let(:user) { create(:'account_service/user') }
  let(:user_id) { user.id }
  let(:request_context_id) { course.context_id }
  let(:course_context) { create(:'account_service/context') }
  let(:course) { create(:course, :active, course_code: 'the_course', context_id: course_context.id) }
  let(:section) { create(:section, course:, published: true) }
  let(:item) { create(:item, section:, content: quiz, exercise_type: 'main') }
  let(:my_enrollment) { create(:enrollment, course:, user_id:) }

  let(:quiz) { create(:'quiz_service/quiz') }

  let(:submission_id) { short_uuid(requested_submission.id) }
  let(:requested_submission) do
    create(:'quiz_service/quiz_submission',
      quiz:,
      user_id: user.id,
      course_id: course.id,
      quiz_submission_time: 1.hour.ago)
  end
  let(:permissions) { %w[course.content.access.available] }

  before do
    quiz_question = create(:'quiz_service/multiple_choice_question', quiz:, points: 10.0)
    create(:'quiz_service/quiz_submission_question',
      quiz_submission: requested_submission,
      quiz_question_id: quiz_question.id,
      points: 5.0)
    role = create(:'account_service/role', permissions:)
    create(:'account_service/grant', principal: user, role:, context: course_context)
    sign_in(user:)

    Stub.request(:course, :get, '/enrollments', query: {course_id: course.id, user_id:})
      .to_return Stub.json([CourseService::EnrollmentDecorator.new(my_enrollment).as_json(api_version: 1)])
  end

  context 'with a submitted attempt' do
    context 'when the submission belongs to the current user' do
      it 'the requested submission is displayed' do
        show
        expect(response).to be_successful
        expect(Capybara.string(response.body)).to have_text '5.0 of 10.0 points achieved'
      end

      context 'when selecting the highest score' do
        let(:params) { {highest_score: true} }

        it 'shows the best attempt from the current learner' do
          create(:'quiz_service/quiz_submission', :submitted, quiz:, user:, fudge_points: 7)
          create(:'quiz_service/quiz_submission', :submitted, quiz:, fudge_points: 9)

          show

          expect(Capybara.string(response.body)).to have_text '7.0 of 10.0 points achieved'
        end
      end

      it 'creates a visit' do
        show
        expect(CourseService::Visit.exists?(user_id:, item_id: item.id)).to be true
      end
    end

    context 'when the requested submission does not belong to the current user' do
      let(:requested_submission) do
        create(:'quiz_service/quiz_submission',
          quiz:,
          course_id: course.id,
          quiz_submission_time: 1.hour.ago,
          fudge_points: 0.0)
      end

      it 'shows an error about lack of permissions and redirects to the home page' do
        show
        expect(flash['error'].first).to eq 'You do not have sufficient permissions for this action.'
        expect(response).to redirect_to root_url
      end

      it 'does not create a visit' do
        show
        expect(CourseService::Visit.exists?(user_id:, item_id: item.id)).to be false
      end
    end
  end

  context 'when the request has both an invalid submission ID and an unsupported format' do
    let(:submission_id) { 'highLightTitle.png' }

    it 'responds with 404 Not Found' do
      expect { show }.to raise_error Status::NotFound
      expect(CourseService::Visit.exists?(user_id:, item_id: item.id)).to be false
    end
  end
end
