# frozen_string_literal: true

require 'spec_helper'

describe Admin::Statistics::Course::TotalQuizPerformance do
  it 'aggregates graded quiz performance and ignores a quiz with no available points' do
    section = create(:section, published: true)
    quiz = create(:'quiz_service/quiz')
    question = create(:'quiz_service/multiple_choice_question', quiz:, points: 100)
    submission = create(:'quiz_service/quiz_submission', :submitted, quiz:)
    create(:'quiz_service/quiz_submission_question', quiz_submission: submission, quiz_question_id: question.id, points: 80)
    create(:item, section:, content: quiz, exercise_type: 'main', published: true)
    create(:item, section:, content: create(:'quiz_service/quiz'), exercise_type: 'bonus', published: true)

    expect(described_class.call(course_id: section.course_id, type: :graded)).to eq(0.8)
  end
end
