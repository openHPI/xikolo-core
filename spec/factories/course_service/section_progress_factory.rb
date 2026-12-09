# frozen_string_literal: true

FactoryBot.define do
  factory :'course_service/section_progress' do
    association :section, factory: :'course_service/section'
    association :user, factory: :'account_service/user'
  end
end
