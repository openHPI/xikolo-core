# frozen_string_literal: true

module QuizService
class AttemptsHandler # rubocop:disable Layout/IndentationWidth
  attr_reader :course_id, :user_id

  def initialize(course_id, user_id)
    @course_id = course_id
    @user_id = user_id
  end

  def unlock_assignments
    # TODO: throw rollback event if error occurs
    course_service = Xikolo.api(:course).value!
    sections = course_service.rel(:sections).get({course_id:}).value!
    quiz_items = sections.map do |section|
      course_service
        .rel(:items)
        .get({section_id: section['id'], content_type: 'QuizService::Quiz', exercise_type: 'main'})
    end.flat_map(&:value!)

    quiz_items.each do |quiz_item|
      quiz = Quiz.find quiz_item['content_id']
      attempts = UserQuizAttempts.new user_id:, quiz_id: quiz_item['content_id']

      unless attempts.remaining_attempts(allowed_attempts: quiz.allowed_attempts).positive?
        quiz.additional_attempts.find_or_initialize_by(user_id:).update!(count: 1)
      end
    end
  end
end
end
