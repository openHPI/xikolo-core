# frozen_string_literal: true

require 'spec_helper'

describe QuizService::ResultReporter, type: :model do
  it 'reports a scaled question-pool score in tenths of a point' do
    quiz = create(:'quiz_service/quiz', question_pool: true)
    item = create(:'course_service/item', :quiz,
      content: quiz, exercise_type: 'exam', published: false, max_dpoints: 100)
    submission = create(:'quiz_service/quiz_submission', :submitted, quiz:, course: item.course)
    question = create(:'quiz_service/multiple_choice_question', quiz:, points: 3)
    create(:'quiz_service/quiz_submission_question', quiz_submission: submission, quiz_question_id: question.id, points: 2)

    QuizService::ReportQuizResultsJob.perform_now(submission.id)

    expect(CourseService::Result.find(submission.id).dpoints).to eq(67)
  end
end
