# frozen_string_literal: true

module QuizService
class UserQuizAttempts # rubocop:disable Layout/IndentationWidth
  attr_reader :user_id, :quiz_id, :additional_attempts, :attempts

  def initialize(user_and_quiz_hash)
    @user_id = user_and_quiz_hash[:user_id]
    @quiz_id = user_and_quiz_hash[:quiz_id]

    additional_attempts_entry = AdditionalQuizAttempt.find_by(user_id:, quiz_id:)
    @additional_attempts = additional_attempts_entry&.count.to_i

    @attempts = QuizSubmission.where(user_id:, quiz_id:).where_submitted(true).count
  end

  def remaining_attempts(allowed_attempts:)
    allowed_attempts + additional_attempts.to_i - attempts
  end
end
end
