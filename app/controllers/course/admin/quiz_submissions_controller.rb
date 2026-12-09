# frozen_string_literal: true

class Course::Admin::QuizSubmissionsController < Abstract::FrontendController
  include CourseContextHelper

  def add_attempt
    authorize! 'quiz.submission.grant_attempt'

    if params[:user_id] && params[:quiz_id]
      quiz = QuizService::Quiz.find(UUID(params[:quiz_id]).to_s)
      raise ActiveRecord::RecordNotFound unless quiz.item&.course_id == the_course.id

      quiz.grant_additional_attempt!(UUID(params[:user_id]).to_s)
    end

    add_flash_message :success, t(:'flash.success.quiz_attempt_added')
  rescue ActiveRecord::RecordNotFound, ActiveRecord::RecordInvalid, ArgumentError, TypeError
    add_flash_message :error, t(:'flash.error.quiz_attempt_failed')
  ensure
    redirect_back_or_to(root_path)
  end

  def add_fudge_points
    authorize! 'quiz.submission.manage'

    submission = the_course.quiz_submissions.find(params.expect(:id))
    submission.update_submission!(fudge_points: params.require(:fudge_points).to_f)

    add_flash_message :success, t(:'flash.success.fudge_points_added')
  rescue ActiveRecord::RecordNotFound, ActiveRecord::RecordInvalid, ActionController::ParameterMissing
    add_flash_message :error, t(:'flash.error.fudge_points_failed')
  ensure
    redirect_back_or_to(root_path)
  end

  private

  def auth_context
    the_course.context_id
  end
end
