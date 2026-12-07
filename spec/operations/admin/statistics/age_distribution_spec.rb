# frozen_string_literal: true

require 'spec_helper'

describe Admin::Statistics::AgeDistribution do
  it 'formats shares as percentages and merges optional course columns' do
    course = create(:'course_service/course')
    students = AccountService::Group.find_by!(name: course.students_group_name)
    create(:'account_service/user', born_at: 25.years.ago.to_date)
    [35, 45].each do |age|
      student = create(:'account_service/user', born_at: age.years.ago.to_date)
      create(:'account_service/membership', user: student, group: students)
    end
    create(:'account_service/user', born_at: nil)

    rows = described_class.call(course_id: course.id)

    group_20_29 = rows.find {|r| r['age_group'] == '20-29' }
    group_30_39 = rows.find {|r| r['age_group'] == '30-39' }

    expect(group_20_29).to include(
      'global_count' => 1,
      'global_share' => '33.33%'
    )

    expect(group_30_39).to include(
      'global_count' => 1,
      'global_share' => '33.33%',
      'course_count' => 1,
      'course_share' => '50.0%'
    )
  end
end
