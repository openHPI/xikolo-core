# frozen_string_literal: true

FactoryBot.define do
  factory :'course_service/channel' do
    sequence(:code) {|n| "channel-#{n}" }
    title_translations { {'de' => 'Channel DE', 'en' => 'Channel EN'} }

    public { true }

    archived { false }

    trait :full_blown do
      description { {en: 'This is an awesome channel.'} }
      subtitle { {en: 'Awesome channel subtitle'} }
    end
  end
end
