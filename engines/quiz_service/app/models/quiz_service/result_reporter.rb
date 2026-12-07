# frozen_string_literal: true

module QuizService
class ResultReporter # rubocop:disable Layout/IndentationWidth
  def initialize(quiz_id)
    @quiz_id = quiz_id
  end

  def report!(submission)
    return unless submission.submitted?

    course_api.rel(:result).put(
      {
        user_id: submission.user_id,
        item_id: item['id'],
        points: reported_points(submission),
      },
      params: {id: submission.id}
    ).value!
  end

  private

  def item
    @item ||= course_api.rel(:items).get({content_id: @quiz_id}).value!.first
  end

  def reported_points(submission)
    return submission.points unless submission.quiz.question_pool?
    return 0 if submission.max_points.zero?

    (submission.points / submission.max_points * item['max_points']).round(1)
  end

  def course_api
    @course_api ||= Xikolo.api(:course).value!
  end
end
end
