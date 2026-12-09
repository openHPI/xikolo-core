# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Multiple Choice Questions: Delete', type: :request do
  subject(:deletion) { api.rel(:multiple_choice_question).delete({id: question.id}).value! }

  let(:api) { restify_with_headers(quiz_service_url).get.value! }
  let!(:question) { create(:'quiz_service/multiple_choice_question', text:, explanation:) }
  let(:text) { "Headline\ns3://xikolo-quiz/quizzes/1/1/test.jpg" }
  let(:explanation) { "Headline\ns3://xikolo-quiz/quizzes/1/2/foo.jpg" }

  let!(:text_file_delete_stub) do
    stub_request(:delete, "#{test_s3_host}/xikolo-quiz/quizzes/1/1/test.jpg")
  end

  let!(:explanation_file_delete_stub) do
    stub_request(:delete, "#{test_s3_host}/xikolo-quiz/quizzes/1/2/foo.jpg")
  end

  let!(:item) { create(:item, content: question.quiz, exercise_type: 'main', max_points: question.points) }

  it { is_expected.to respond_with :no_content }

  it 'clears the maximum points on the course item' do
    expect { deletion }.to change { item.reload.max_points }.to(nil)
  end

  it 'removes the question' do
    expect { deletion }.to change(QuizService::Question, :count).from(1).to(0)
  end

  it 'deletes the question\'s rich text object' do
    deletion
    expect(text_file_delete_stub).to have_been_requested
  end

  it 'deletes the explanation\'s rich text object' do
    deletion
    expect(explanation_file_delete_stub).to have_been_requested
  end
end
