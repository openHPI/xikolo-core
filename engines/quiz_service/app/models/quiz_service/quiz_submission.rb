# frozen_string_literal: true

module QuizService
class QuizSubmission < ApplicationRecord # rubocop:disable Layout/IndentationWidth
  self.table_name = :quiz_submissions
  has_many :quiz_submission_questions, dependent: :destroy
  has_many :quiz_submission_answers, through: :quiz_submission_questions
  has_many :assigned_questions, through: :quiz_submission_questions, source: :question
  has_one :quiz_submission_snapshot, dependent: :destroy
  belongs_to :quiz
  belongs_to :user, class_name: 'AccountService::User'
  belongs_to :course, class_name: 'CourseService::Course', inverse_of: :quiz_submissions
  has_one :item, through: :quiz, class_name: 'CourseService::Item'

  default_scope -> { order(:created_at) }

  class << self
    # FIXME: After call of this scope, model will be loaded!
    def sort_by_rating
      all.sort {|x, y| y.points <=> x.points }
    end

    def where_submitted(submitted)
      if submitted
        where.not(quiz_submission_time: nil)
      else
        where(quiz_submission_time: nil)
      end
    end

    def by_user(uid)
      where(user_id: uid)
    end

    def unsubmitted
      where(quiz_submission_time: nil)
    end
  end

  def snapshot!(submission_data)
    with_lock do
      raise StandardError.new('Cannot save a snapshot after hand-in') if submitted?

      snapshot = quiz_submission_snapshot || build_quiz_submission_snapshot
      snapshot.update!(data: submission_data, updated_at: Time.current)
      snapshot
    end
  end

  def update_submission!(answers: nil, finalize: false, fudge_points: nil)
    finalized = transaction do
      lock! if answers.present?
      record_answers!(answers)
      handed_in = finalize && finalize!
      update!(fudge_points:) if fudge_points
      handed_in
    end

    schedule_report! if finalized || fudge_points
    preaggregate_statistics!
  end

  def report_result!
    ResultReporter.new(quiz_id).report!(self)
  end

  def restore_answers!
    with_lock do
      record_answers!(yield)
      finalize!
    end

    schedule_report!
    preaggregate_statistics!
  end

  def points
    (quiz_submission_questions.sum(&:points) + fudge_points).round(1)
  end

  def question_count
    quiz_submission_questions.length
  end

  def max_points
    return quiz.max_points unless quiz.question_pool?

    assigned_questions.sum(:points)
  end

  def score_percentage
    return 0 if max_points.zero?

    points.to_f * 100 / max_points.to_f
  end

  def questions
    return quiz.questions unless quiz.question_pool?

    quiz.questions.joins(:quiz_submission_questions)
      .where(quiz_submission_questions: {quiz_submission_id: id})
      .reorder('quiz_submission_questions.position', 'quiz_submission_questions.created_at')
  end

  def snapshot_id
    quiz_submission_snapshot&.id
  end

  def quiz_access_time
    created_at
  end

  def submitted?
    !quiz_submission_time.nil?
  end

  # Did the learner reach the exam's passing threshold? Exams grade against the
  # maximum points of the question set the learner actually got.
  def passed?
    return false if quiz.pass_percentage.blank?

    score_percentage >= quiz.pass_percentage
  end

  # Was this object inserted or updated on last save?
  def just_created?
    saved_change_to_attribute?(:created_at, from: nil)
  end

  def schedule_report!
    ReportQuizResultsJob.perform_later id
  end

  def preaggregate_statistics!
    return unless submitted?

    questions = if quiz.question_pool?
                  assigned_questions
                else
                  quiz.questions
                end
    questions.each do |quiz_question|
      # Arguments for `perform` must be simple JSON data types.
      # The date string is parsed as `DateTime` in the job.
      UpdateQuestionStatisticsJob.set(wait: 2.hours).perform_later(quiz_question.id, Time.zone.now.to_s)
    end
  end

  private

  def record_answers!(answers)
    return if answers.blank?

    raise ActiveRecord::RecordInvalid if quiz_submission_answers.exists?

    answers.each do |question_id, answer|
      if quiz.question_pool?
        submission_question = assigned_submission_question!(question_id)
        question = submission_question.question
      else
        question = quiz.questions.find(question_id)
        submission_question = quiz_submission_questions.find_or_create_by!(question:)
      end

      question.create_answer!(submission_question, answer)
      question.update_points_from_submission(submission_question, answer)
    end
  end

  def assigned_submission_question!(question_id)
    submission_question = quiz_submission_questions.find_by(quiz_question_id: question_id)
    return submission_question if submission_question&.question

    Question.find(question_id)
    raise ActiveRecord::RecordInvalid.new(self)
  end

  def finalize!
    return false if submitted?

    update!(quiz_submission_time: Time.current, quiz_version_at: quiz_access_time)
  end
end
end
