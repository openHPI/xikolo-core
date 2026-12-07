# frozen_string_literal: true

require 'spec_helper'

describe QuizService::FreeTextQuestion, type: :model do
  subject { question }

  let(:question) { create(:'quiz_service/free_text_question') }

  describe '#shuffle_answers' do
    subject { super().shuffle_answers }

    it { is_expected.to be false }

    it 'cannot be set to true' do
      expect do
        question.update(shuffle_answers: true)
      end.not_to change { question.reload.shuffle_answers }
    end
  end

  describe '#update_points_from_submission' do
    let(:question) { create(:'quiz_service/free_text_question', case_sensitive: true, points: 5.0) }
    let(:submission_question) do
      create(:'quiz_service/quiz_submission_question', quiz_question_id: question.id)
    end
    let(:answer) { create(:'quiz_service/free_text_answer', question:, text: 'Ruby') }

    it 'awards points for a matching answer among several alternatives' do
      create(:'quiz_service/free_text_answer', question:, text: 'Rails')

      question.update_points_from_submission(submission_question, answer.id => 'Rails')

      expect(submission_question.reload.points).to eq 5.0
    end

    it 'awards no points for an incorrect answer' do
      question.update_points_from_submission(submission_question, answer.id => 'Python')

      expect(submission_question.reload.points).to eq 0.0
    end

    it 'awards no points for different capitalization when matching is case sensitive' do
      question.update_points_from_submission(submission_question, answer.id => 'RUBY')

      expect(submission_question.reload.points).to eq 0.0
    end

    it 'accepts different capitalization when matching is case insensitive' do
      question.update!(case_sensitive: false)

      question.update_points_from_submission(submission_question, answer.id => 'RUBY')

      expect(submission_question.reload.points).to eq 5.0
    end
  end
end
