# frozen_string_literal: true

require 'spec_helper'

describe 'Quiz submissions: Grant additional attempt', type: :request do
  subject(:grant_attempt) do
    post "/learn/#{course.id}/add_attempt", params: {user_id: learner.id, quiz_id: quiz.id}
  end

  let(:quiz) { create(:'quiz_service/quiz') }
  let(:learner) { create(:'account_service/user') }
  let(:course) { create(:'course_service/course') }
  let(:user) { create(:'account_service/user') }

  before do
    create(:'course_service/item', :homework, content: quiz, section: create(:'course_service/section', course:))

    sign_in(user:)
    role = create(:'account_service/role', permissions: ['quiz.submission.grant_attempt'])
    create(:'account_service/grant', principal: user, role:)
  end

  it 'grants the learner an additional quiz attempt' do
    expect { grant_attempt }.to change {
      QuizService::AdditionalQuizAttempt.find_by(quiz_id: quiz.id, user_id: learner.id)&.count.to_i
    }.from(0).to(1)

    expect(response).to redirect_to '/'
  end
end
