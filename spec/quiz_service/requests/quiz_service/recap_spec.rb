# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Recap: Load questions for recap', type: :request do
  subject { api.rel(:questions).get({**params, selftests: true}).value! }

  let(:api) { restify_with_headers(quiz_service_url).get.value! }
  let(:params) { {} }
  let(:first_course) { create(:course) }
  let(:second_course) { create(:course) }

  # Create a quiz with two questions: an empty one and one with two answers
  let!(:quiz) do
    create(:'quiz_service/quiz').tap do |quiz|
      create_list(:'quiz_service/multiple_choice_question', 2, quiz_id: quiz.id)

      create(:'quiz_service/multiple_choice_question', quiz_id: quiz.id).tap do |question|
        create_list(:'quiz_service/answer', 2, question:)
      end
    end
  end

  # Create a second quiz with one question that has four answers
  let!(:quiz2) do
    create(:'quiz_service/quiz').tap do |quiz2|
      create(:'quiz_service/multiple_choice_question', quiz_id: quiz2.id).tap do |question|
        create_list(:'quiz_service/answer', 4, question:)
      end
    end
  end

  before do
    first_section = create(:section, course: first_course, published: true)
    second_section = create(:section, course: second_course, published: true)
    create(:item, section: first_section, content: quiz, exercise_type: 'selftest', published: true)
    create(:item, section: second_section, content: quiz2, exercise_type: 'selftest', published: true)
  end

  it { is_expected.to respond_with :ok }
  it { is_expected.to have(2).items }
  it { is_expected.to all include('text', 'answers') }

  context 'with given course_id' do
    let(:params) { super().merge(course_id: second_course.id) }

    it { is_expected.to respond_with :ok }
    it { is_expected.to have(1).item }
    it { is_expected.to all include('text', 'answers') }
  end
end
