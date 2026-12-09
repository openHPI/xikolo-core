# frozen_string_literal: true

require 'spec_helper'

describe QuizService::Regrading::UpdateCourseResults, type: :model do
  subject(:update_results) { described_class.new(Logger.new(IO::NULL), quiz.id) }

  let!(:quiz) { create(:'quiz_service/quiz') }
  let!(:question) { create(:'quiz_service/free_text_question', quiz:, points: 5) }
  let!(:answer) { create(:'quiz_service/free_text_answer', question:, text: 'foo') }

  let!(:correct_submission) do
    create(:'quiz_service/quiz_submission', :submitted, quiz:).tap do |submission|
      create(:'quiz_service/quiz_submission_question', quiz_submission: submission, quiz_question_id: question.id, points: nil).tap do |submission_question|
        create(:'quiz_service/quiz_submission_free_text_answer', quiz_answer_id: answer.id, quiz_submission_question: submission_question, user_answer_text: 'foo')
      end
    end
  end

  let!(:wrong_submission) do
    create(:'quiz_service/quiz_submission', :submitted, quiz:).tap do |submission|
      create(:'quiz_service/quiz_submission_question', quiz_submission: submission, quiz_question_id: question.id, points: nil).tap do |submission_question|
        create(:'quiz_service/quiz_submission_free_text_answer', quiz_answer_id: answer.id, quiz_submission_question: submission_question, user_answer_text: 'bar')
      end
    end
  end

  let!(:item) { create(:item, content: quiz, exercise_type: 'main') }

  it 'stores the updated course results for both submissions' do
    update_results.run!

    expect(CourseService::Result.where(item:)).to contain_exactly(
      have_attributes(user_id: correct_submission.user_id, dpoints: 50),
      have_attributes(user_id: wrong_submission.user_id, dpoints: 0)
    )
  end
end
