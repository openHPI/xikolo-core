# frozen_string_literal: true

require 'spec_helper'
require 'active_support/testing/time_helpers'

describe QuizSubmissionController, type: :controller do
  let(:user) { create(:'account_service/user') }
  let(:course_id) { SecureRandom.uuid }
  let(:course) { create(:'course_service/course', id: course_id) }
  let(:section) { create(:'course_service/section', course:) }
  let(:item_id) { item.id }
  let(:quiz) { create(:'quiz_service/quiz', time_limit_seconds: 600) }
  let(:quiz_id) { quiz.id }
  let(:submission_id) { SecureRandom.uuid }
  let(:question_id) { SecureRandom.uuid }
  let(:permissions) { ['course.content.access.available'] }
  let(:item_submission_deadline) { 4.days.from_now }
  let(:item) do
    create(:'course_service/item', section:, content: quiz,
      exercise_type: 'main', submission_deadline: item_submission_deadline)
  end

  before do
    sign_in(user:, permissions:)

    Stub.request(:quiz, :get, '/questions',
      query: {per_page: 250, quiz_id: quiz_id}).to_return Stub.json([{
        id: question_id,
      title: 'Question Title',
      position: 1,
      quiz_id: quiz_id,
      content_type: 'quiz_question',
      }])
    Stub.request(:quiz, :get, "/quizzes/#{quiz_id}").to_return Stub.json({
      id: quiz_id,
      current_time_limit_seconds: 600, # 10 minutes
    })

    stub_request(:get, %r{http://localhost:3000/course_service/enrollments\?course_id=.*&user_id=#{Regexp.escape(user.id)}})
      .to_return(status: 200, body: '[]', headers: {'Content-Type' => 'application/json'})

    allow(controller).to receive(:create_visit!)
    allow(controller).to receive(:shuffle_answers)
    allow(controller).to receive(:set_page_title)
    allow(controller).to receive(:short_uuid) {|uuid| uuid[0..5] }

    allow(controller).to receive(:submission_in_time?).and_return(true)
  end

  describe '#new' do
    subject(:request_action) { get :new, params: {course_id:, item_id:} }

    context 'when quiz has not been started yet' do
      it 'sets @counter_end_timediff to a 10-minute duration' do
        request_action

        diff = assigns(:counter_end_timediff)
        expect(diff).to be_a(Numeric)
        expect(diff).to be_positive
        expect(diff).to be <= 10.minutes.to_i
      end
    end

    context 'when quiz started 7 minutes ago' do
      before do
        create(:'quiz_service/quiz_submission', quiz:, user:, course:, created_at: 7.minutes.ago)
      end

      it 'sets @counter_end_timediff to a 3-minute duration' do
        request_action
        diff = assigns(:counter_end_timediff)
        expect(diff).to be_a(Numeric)
        expect(diff).to be_positive
        expect(diff).to be <= 3.minutes.to_i
      end
    end

    context 'When there is no submission_deadline' do
      let(:item_submission_deadline) { nil }

      it 'sets @counter_end_timediff to 10.minutes.ago' do
        request_action

        diff = assigns(:counter_end_timediff)

        expect(diff).to be_a(Numeric)
        expect(diff).to be_positive
        expect(diff).to be <= 10.minutes.to_i
      end
    end
  end

  describe '#shuffle_answers' do
    before { allow(controller).to receive(:shuffle_answers).and_call_original }

    let(:answer_texts) { %w[A1 A2 A3 A4 A5 A6] }
    let(:other_submission_id) { SecureRandom.uuid }

    def build_quiz(shuffle: true)
      answers = answer_texts.map do |text|
        Xikolo::Quiz::Answer.new id: SecureRandom.uuid, text: text
      end
      question = Xikolo::Quiz::MultipleChoiceQuestion.new id: question_id, shuffle_answers: shuffle
      allow(question).to receive(:answers).and_return(answers)
      instance_double(Xikolo::Quiz::Quiz, questions: [question])
    end

    it 'shuffles the answers' do
      quiz = build_quiz
      controller.send(:shuffle_answers, quiz, submission_id)
      expect(quiz.questions.first.answers.map(&:text)).not_to eq answer_texts
    end

    it 'shuffles answers differently for different submissions' do
      quiz_a = build_quiz
      quiz_b = build_quiz
      controller.send(:shuffle_answers, quiz_a, submission_id)
      controller.send(:shuffle_answers, quiz_b, other_submission_id)

      expect(quiz_a.questions.first.answers.map(&:text)).not_to eq quiz_b.questions.first.answers.map(&:text)
    end

    it 'shuffles answers identically for repeated views of the same submission' do
      quiz_a = build_quiz
      quiz_b = build_quiz
      controller.send(:shuffle_answers, quiz_a, submission_id)
      controller.send(:shuffle_answers, quiz_b, submission_id)

      expect(quiz_a.questions.first.answers.map(&:text)).to eq quiz_b.questions.first.answers.map(&:text)
    end

    it 'does not shuffle answers when disabled for the question' do
      quiz = build_quiz(shuffle: false)
      controller.send(:shuffle_answers, quiz, submission_id)
      expect(quiz.questions.first.answers.map(&:text)).to eq answer_texts
    end
  end
end
