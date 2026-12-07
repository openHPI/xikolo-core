# frozen_string_literal: true

FactoryBot.define do
  factory :faq do
    association :channel, factory: :'course_service/channel'

    question_translations { {'de' => 'Frage?', 'en' => 'Question?'} }
    answer_translations { {'de' => 'Antwort', 'en' => 'Answer'} }
  end
end
