# frozen_string_literal: true

require 'spec_helper'

describe QuizResultPresenter, type: :presenter do
  subject(:presenter) { described_class.new quiz, submission }

  let(:quiz) { Xikolo::Quiz::Quiz.new(max_points: 8.0) }
  let(:submission) { instance_double(QuizService::QuizSubmission, points: 7.0, max_points: 8.0) }

  describe '#passed?' do
    it 'returns false for an ordinary quiz' do
      expect(presenter).not_to be_passed
    end

    context 'with an exam' do
      let(:quiz) { Xikolo::Quiz::Quiz.new(question_pool: true) }
      let(:submission) { instance_double(QuizService::QuizSubmission, passed?: true) }

      it 'uses the pass decision from the submission' do
        expect(presenter).to be_passed
      end
    end
  end

  describe '#percentage' do
    subject(:percentage) { presenter.percentage }

    it 'uses the computed score of a saved submission' do
      attempt = create(:'quiz_service/quiz_submission', fudge_points: 7.0)
      create(:'quiz_service/multiple_choice_question', quiz: attempt.quiz, points: 8.0)

      result = described_class.new(quiz, attempt).percentage

      expect(result).to eq 87
    end

    it 'calculates the percentage correctly and rounds down' do
      expect(percentage).to eq 87
    end

    context 'with full points' do
      let(:submission) { instance_double(QuizService::QuizSubmission, points: 8.0, max_points: 8.0) }

      it 'gives 100 percent' do
        expect(percentage).to eq 100
      end
    end

    context 'with a selected question-pool maximum' do
      let(:quiz) { Xikolo::Quiz::Quiz.new(max_points: 24.0) }

      it 'uses the selected questions maximum instead of the whole pool maximum' do
        expect(percentage).to eq 87
      end
    end

    context 'when the submission has zero maximum points' do
      let(:submission) { instance_double(QuizService::QuizSubmission, points: 0, max_points: 0) }

      it 'gives zero percent' do
        expect(percentage).to eq 0
      end
    end
  end
end
