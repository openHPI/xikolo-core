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
  let(:permissions) { ['course.content.access.available'] }
  let(:item_submission_deadline) { 4.days.from_now }
  let(:item) do
    create(:'course_service/item', section:, content: quiz,
      exercise_type: 'main', submission_deadline: item_submission_deadline)
  end

  describe '#new' do
    subject(:request_action) { get :new, params: {course_id:, item_id:} }

    before do
      freeze_time
      sign_in(user:, permissions:)
      create(:enrollment, course:, user_id: user.id)
    end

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
      before { create(:'quiz_service/quiz_submission', quiz:, user:, course:, created_at: 7.minutes.ago) }

      it 'sets @counter_end_timediff to a 3-minute duration' do
        request_action
        diff = assigns(:counter_end_timediff)
        expect(diff).to be_a(Numeric)
        expect(diff).to be_positive
        expect(diff).to be <= 3.minutes.to_i
      end
    end

    context 'when there is no submission deadline' do
      let(:item_submission_deadline) { nil }

      it 'sets the remaining time to 10 minutes' do
        request_action

        diff = assigns(:counter_end_timediff)

        expect(diff).to be_a(Numeric)
        expect(diff).to be_positive
        expect(diff).to be <= 10.minutes.to_i
      end
    end
  end

  describe 'question answer order' do
    let(:answer_texts) { %w[A1 A2 A3 A4 A5 A6] }
    let(:shuffle) { true }
    let(:question) do
      create(:'quiz_service/multiple_choice_question',
        id: '00000000-0000-4444-9999-000000000003', quiz:, shuffle_answers: shuffle)
    end
    let(:submission) do
      create(:'quiz_service/quiz_submission', id: '00000000-0000-4444-9999-000000000001', quiz:, user:)
    end

    before do
      answer_texts.each_with_index do |text, index|
        create(:'quiz_service/text_answer', question:, text:, position: index + 1)
      end
    end

    def answers_for(attempt)
      controller.instance_variable_set(:@submission, attempt)
      controller.send(:load_questions)
      controller.view_assigns.fetch('questions').sole.answers.map(&:text)
    end

    it 'shuffles the answers' do
      expect(answers_for(submission)).not_to eq answer_texts
    end

    it 'shuffles answers differently for different submissions' do
      other_attempt = create(:'quiz_service/quiz_submission',
        id: '00000000-0000-4444-9999-000000000002', quiz:, user:)

      expect(answers_for(submission)).not_to eq answers_for(other_attempt)
    end

    it 'shuffles answers identically for repeated views of the same submission' do
      expect(answers_for(submission)).to eq answers_for(submission.reload)
    end

    context 'when shuffling is disabled for the question' do
      let(:shuffle) { false }

      it 'keeps the original answer order' do
        expect(answers_for(submission)).to eq answer_texts
      end
    end
  end
end
