# frozen_string_literal: true

require 'spec_helper'

describe QuizService::AttemptsHandler, type: :handler do
  subject(:handler) { described_class.new(course_id, user_id) }

  let!(:quiz) { create(:'quiz_service/quiz') }
  let(:user_id) { create(:'account_service/user').id }
  let(:course) { create(:course) }
  let(:course_id) { course.id }

  before do
    section = create(:section, course:)
    create(:item, section:, content: quiz, exercise_type: 'main')
  end

  describe '#unlock_assignments' do
    subject(:unlock) { handler.unlock_assignments }

    context 'with previous attempt' do
      before do
        create(:'quiz_service/quiz_submission', :submitted, quiz_id: quiz.id, user_id:)
      end

      it 'creates an additional attempt' do
        expect { unlock }.to change {
          QuizService::UserQuizAttempts.new(
            user_id:, quiz_id: quiz.id
          ).additional_attempts
        }.from(0).to(1)
      end
    end

    context 'without a previous attempt' do
      it 'does not create an additional attempt' do
        expect { unlock }.not_to change {
          QuizService::UserQuizAttempts.new(
            user_id:, quiz_id: quiz.id
          ).additional_attempts
        }
      end
    end
  end
end
