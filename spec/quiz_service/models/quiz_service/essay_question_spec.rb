# frozen_string_literal: true

require 'spec_helper'

describe QuizService::EssayQuestion, type: :model do
  it 'stores a long essay without a predefined answer and awards full points' do
    question = create(:'quiz_service/essay_question', points: 10.0)
    submission_question = create(:'quiz_service/quiz_submission_question', quiz_question_id: question.id)
    text = 'An essay response. ' * 20

    question.create_answer!(submission_question, text)
    question.update_points_from_submission(submission_question, text)

    expect(submission_question.quiz_submission_answers.sole).to have_attributes(
      user_answer_text: text,
      quiz_answer_id: nil
    )
    expect(submission_question.reload.points).to eq 10.0
  end
end
