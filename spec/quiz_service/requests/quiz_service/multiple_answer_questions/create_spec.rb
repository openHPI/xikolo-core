# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Multiple Answer Questions: Create', type: :request do
  subject(:resource) { api.rel(:multiple_answer_questions).post(payload).value! }

  let(:api) { restify_with_headers(quiz_service_url).get.value! }

  let(:payload) { attributes_for(:'quiz_service/multiple_answer_question', quiz_id: quiz.id) }
  let(:quiz) { create(:'quiz_service/quiz') }

  let!(:item) { create(:item, content: quiz, exercise_type: 'main') }

  it { is_expected.to respond_with :created }

  it 'sets the maximum points on the course item' do
    resource
    expect(item.reload.max_points).to eq(payload[:points])
  end

  it 'creates a new multiple answer question' do
    expect { resource }.to change(QuizService::MultipleAnswerQuestion, :count).from(0).to(1)
  end

  context 'without a type attribute' do
    let(:payload) { super().except(:type) }

    it 'creates a new multiple answer question' do
      expect { resource }.to change(QuizService::MultipleAnswerQuestion, :count).from(0).to(1)
    end
  end
end
