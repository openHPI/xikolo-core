# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Multiple Choice Questions: Update', type: :request do
  subject(:resource) { api.rel(:multiple_choice_question).put(payload, params: {id: question.id}).value! }

  let(:api) { restify_with_headers(quiz_service_url).get.value! }
  let(:payload) { {points: 10.0, shuffle_answers: true} }

  let!(:question) { create(:'quiz_service/multiple_choice_question') }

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
end
