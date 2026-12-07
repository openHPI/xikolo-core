# frozen_string_literal: true

module QuizService
  class QuizSubmissionSnapshot < ApplicationRecord
    self.table_name = :quiz_submission_snapshots

    belongs_to :quiz_submission

    serialize :data, coder: QuizSubmissionDataSerializer

    def recoverable?
      return false if !quiz_submission.submitted? && quiz_submission.quiz.question_pool?

      data.present? && quiz_submission.quiz_submission_answers.empty?
    end

    def recover!
      quiz_submission.restore_answers! do
        reload(lock: true)
        raise ActiveRecord::RecordInvalid unless recoverable?

        data
      end
    end
  end
end
