# frozen_string_literal: true

FactoryBot.define do
  factory :'course_service/course_subscription', class: 'PinboardService::CourseSubscription' do
    course_id { association(:'course_service/course', strategy: :create).id }
    user_id { association(:'account_service/user', strategy: :create).id }
  end
end
