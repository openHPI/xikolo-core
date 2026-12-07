# frozen_string_literal: true

class QuizResultPresenter
  include ProgressHelper

  def initialize(quiz, submission)
    @quiz = quiz
    @submission = submission
  end

  def submission_question_for(question_id)
    @submission_questions ||= @submission.quiz_submission_questions.index_by(&:quiz_question_id)
    @submission_questions[question_id]
  end

  ##
  # Determine the achieved percentage in the current submission
  #
  def percentage
    calc_progress(@submission.points, max_points)
  end

  def max_points
    @submission.max_points
  end

  ##
  # Did the learner pass the exam with this submission? Only meaningful for
  # exams (question-pool quizzes); returns `false` for all other quiz types.
  #
  def exam?
    @quiz['question_pool'] == true
  end

  def passed?
    return false unless exam?

    max = max_points.to_f
    return false if max.zero?

    @submission.points.to_f * 100 / max >= (@quiz['pass_percentage'] || 70)
  end
end
