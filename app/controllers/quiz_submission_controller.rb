# frozen_string_literal: true

class QuizSubmissionController < Abstract::FrontendController
  include CourseContextHelper
  include ItemContextHelper

  before_action :ensure_logged_in

  inside_course
  inside_item

  respond_to :json

  def show
    the_quiz
    Acfs.run # Load shared promises
    course_item = item_for_navigation

    raise TypeError unless course_item.quiz?
    raise Status::NotFound if (uuid = UUID4.try_convert(params[:id])).nil?

    submissions = course_item.content.submissions
    submission_from_url = submissions.find(uuid.to_s)
    # Access submission only if owner or course admin
    unless submission_from_url.user_id == current_user.id || current_user.allowed?('quiz.submission.manage')
      add_flash_message :error, t(:'flash.error.not_authorized')
      return redirect_to root_url, status: :see_other
    end

    create_visit!

    selected = submission_from_url
    if highest_score?
      attempts = submissions.by_user(current_user.id).includes(:quiz_submission_questions)
      attempts = attempts.reorder(quiz_submission_time: :desc) if newest_first?
      selected = attempts.sort_by_rating.first || selected
    end
    @submission = submissions
      .includes(quiz_submission_questions: :quiz_submission_answers)
      .find(selected.id)
    @quiz = Xikolo::Quiz::Quiz.find course_item.content_id do |quiz|
      enqueue_quiz_questions_with_answers(quiz, submission: @submission)
    end
    Acfs.run

    unless @submission.submitted?
      redirect_to new_course_item_quiz_submission_path(item_id: params[:item_id]), status: :see_other
      return
    end

    @my_result = QuizResultPresenter.new(@quiz, @submission)

    shuffle_answers @quiz, @submission.id

    set_page_title the_course.title, course_item.title
  rescue ActiveRecord::RecordNotFound
    raise Status::NotFound
  end

  def new
    @quiz = the_quiz

    # Load course, quiz and other main resources
    Acfs.run

    course_item = item_for_navigation
    raise TypeError unless course_item.quiz?
    raise TypeError unless the_quiz && (course_item.content_id == the_quiz.id)

    deadline = course_item.effective_submission_deadline
    if deadline&.past?
      add_flash_message :error, t(:'flash.error.quiz_submissions_submission_deadline_passed')
      return redirect_to course_item_path(id: short_uuid(course_item.id)), status: :see_other
    end

    nowts = DateTime.now.in_time_zone.to_i

    @submission = course_item.content.attempt!(current_user.user)
    unless @submission.persisted?
      add_flash_message :error, t(:'flash.error.quiz_submissions_maximum_reached')
      return redirect_to course_item_path(id: short_uuid(course_item.id)), status: :see_other
    end

    @submission_snapshot = @submission.quiz_submission_snapshot

    unless submission_in_time?(@quiz, @submission, nowts)
      submit!(@submission, @submission_snapshot&.data)
      add_flash_message :error, t(:'flash.error.quiz_submission_time_up')
      return redirect_to course_item_quiz_submission_path(id: short_uuid(@submission.id)), status: :see_other
    end

    create_visit!

    if !@submission.just_created? && @item_presenter.graded?
      add_flash_message :notice, t(:'flash.notice.quiz_submission_still_active')
    end

    # Adjust counter_end_time if deadline would exceed current_time_limit and current_user is not masqueraded
    if deadline &&
       !current_user.instrumented? &&
       !current_user.allowed?('course.content.access')
      submission_deadline = deadline.to_i
    else
      submission_deadline = nil
    end

    quiz_access_time = @submission.quiz_access_time
    quiz_end_time = quiz_access_time ? quiz_access_time.to_i + @quiz.current_time_limit_seconds : nil

    @counter_end_timediff = [
      submission_deadline,
      quiz_end_time,
    ].compact.min - nowts
    @counter_init_timestamp = nowts
    enqueue_quiz_questions_with_answers(@quiz, submission: @submission)
    Acfs.run
    shuffle_answers @quiz, @submission.id

    set_page_title the_course.title, course_item.title
  end

  def create
    course_item = item_for_navigation
    quiz_id = course_item.content_id
    raise ActiveRecord::RecordNotFound unless course_item.quiz? && quiz_id == params[:quiz_id]

    quiz = course_item.content
    submission = quiz.submissions.by_user(current_user.id).find(UUID(params.require(:quiz_submission_id)).to_s)

    # Test if the time for submission is up, including a buffer of 1 minute, e.g.
    # for js auto-submit. Masked users can always create a submission.
    if !submission_in_time?(quiz, submission, 60.seconds.ago.in_time_zone.to_i) && !current_user.instrumented?
      submit! submission unless submission.submitted?
      add_flash_message :error, t(:'flash.error.quiz_submission_time_up')
      return redirect_depending_on_quiz_type quiz, submission
    end

    # Show an error message that no answers were submitted when the submission
    # data is missing, i.e. no answers were selected.
    unless params[:submission]
      submit! submission
      add_flash_message :error, t(:'flash.error.quiz_submission_no_answers')
      return redirect_depending_on_quiz_type quiz, submission
    end

    submit!(submission, submission_answers)

    add_flash_message :success, t(:'flash.success.quiz_submitted')
    redirect_depending_on_quiz_type quiz, submission
  rescue ActiveRecord::RecordNotFound, ActionController::ParameterMissing, ArgumentError
    add_flash_message :error, t(:'flash.error.quiz_submission_failed')
    redirect_to course_item_path(id: short_uuid(params[:item_id])), status: :see_other
  end
  private

  def item_for_navigation
    @item_for_navigation ||= load_course_item(UUID4(params[:item_id]).to_s)
  rescue ActiveRecord::RecordNotFound
    raise Status::Redirect.new 'Item not available', course_resume_path(the_course.id)
  end

  def section_for_navigation
    item_for_navigation.section
  end

  def auth_context
    the_course.context_id
  end

  def create_item_presenter!
    Acfs.on the_quiz do |quiz|
      presenter_class = ItemPresenter.lookup(item)
      @item_presenter = presenter_class.build item, the_course, current_user, quiz
    end
  end

  def highest_score?
    params[:highest_score] == 'true'
  end

  def newest_first?
    params[:newest_first] == 'true'
  end

  def shuffle_answers(quiz, randomkey)
    quiz.questions.select(&:shuffle_answers).each do |question|
      # Random key must be unique per question, so we add the question id
      question.answers.shuffle! random: Random.new(UUID4(randomkey).to_i + UUID4(question.id).to_i)
    end
  end

  def submission_in_time?(quiz, submission, timestamp)
    return true if quiz.current_unlimited_time

    # Convert DateTime into seconds since epoch with `.to_i`
    submission.quiz_access_time.in_time_zone.to_i + quiz.current_time_limit_seconds > timestamp
  end

  def redirect_depending_on_quiz_type(quiz, submission)
    if skip_quiz_instructions?
      redirect_to course_item_quiz_submission_path(id: short_uuid(submission.id)), status: :see_other
    elsif quiz.current_unlimited_attempts || further_quiz_attempt?(quiz)
      redirect_to course_item_path(id: short_uuid(params[:item_id])), status: :see_other
    else
      redirect_to course_item_quiz_submission_path(id: short_uuid(submission.id), highest_score: false),
        status: :see_other
    end
  end

  def further_quiz_attempt?(quiz)
    attempts = QuizService::UserQuizAttempts.new(user_id: current_user.id, quiz_id: quiz.id)
    attempts.remaining_attempts(allowed_attempts: quiz.allowed_attempts).positive?
  end

  def enrollment
    return @enrollment if defined? @enrollment

    @enrollment = the_course.enrollments.active.find_by!(user_id: current_user.id)
  end

  def the_quiz
    promises[:quiz] ||= begin
      promise, fulfiller = create_promise(Xikolo::Quiz::Quiz.new)
      Xikolo::Quiz::Quiz.find UUID(item_for_navigation.content_id) do |quiz|
        enqueue_quiz_questions_with_answers(quiz)
        fulfiller.fulfill quiz
      end

      promise
    end
  end

  def submission_answers
    answers = params[:submission]
    answers.to_unsafe_h if answers.is_a?(ActionController::Parameters)
  end

  def submit!(submission, answers = nil)
    submission.update_submission!(answers:, finalize: true)
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound, ArgumentError
    submission.reload.update_submission!(finalize: true)
  end

  def enqueue_quiz_questions_with_answers(quiz, submission: nil)
    question_params = quiz.question_pool && submission ? {quiz_submission_id: submission.id} : {}
    quiz.enqueue_acfs_request_for_questions(question_params) do |questions|
      questions.each(&:enqueue_acfs_request_for_answers)
    end
  end

  def skip_quiz_instructions?
    %w[selftest survey].include?(item_for_navigation.exercise_type)
  end
end
