# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Multiple Answer Questions: Update', type: :request do
  subject(:resource) { api.rel(:multiple_answer_question).put(payload, params: {id: question.id}).value! }

  let(:api) { restify_with_headers(quiz_service_url).get.value! }
  let(:payload) { {points: 10.0, shuffle_answers: true} }

  let!(:question) { create(:'quiz_service/multiple_answer_question') }

  let!(:item) { create(:item, content: question.quiz, exercise_type: 'main', max_points: 10.0) }

  it { is_expected.to respond_with :no_content }

  context 'when setting the question points' do
    let(:payload) { {points: new_points} }

    context 'with the old value' do
      let(:new_points) { 10.0 }

      it 'does not update the item\'s max_points' do
        expect { resource }.not_to change { item.reload.max_points }
      end
    end

    context 'with a new value' do
      let(:new_points) { 11.0 }

      it 'updates the item\'s max_points' do
        expect { resource }.to change { item.reload.max_points }.from(10.0).to(new_points)
      end
    end
  end

  context 'when changing the question type' do
    let(:payload) { {type: new_type, points: question.points} }
    let(:new_type) { 'QuizService::MultipleChoiceQuestion' }

    it 'updates the question\'s type' do
      resource
      expect(QuizService::Question.first.type).to eql new_type
    end

    context 'with too many correct answers' do
      before do
        create_list(:'quiz_service/answer', 2, question:, correct: true)
      end

      it 'still updates the question\'s type' do
        resource
        expect(QuizService::Question.first.type).to eql new_type
      end
    end
  end
end
