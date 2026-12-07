# frozen_string_literal: true

require 'spec_helper'

describe CourseService::Course::Destroy, type: :operation do
  subject(:action) { described_class.call(course) }

  let(:code) { 'the-course-code' }
  let!(:course) { create(:'course_service/course', course_code: code) }
  let(:group_names) { Xikolo.config.course_groups.keys.map {|name| "course.#{code}.#{name}" } }

  it 'soft-deletes the course' do
    expect { action }.to change(course, :deleted).from(false).to(true)
  end

  it 'does not delete the course' do
    expect { action }.not_to change(CourseService::Course, :count)
  end

  it 'records when the course was flagged for deletion' do
    Timecop.freeze do
      action
      expect(course.reload.deleted_at).to be_within(1.second).of(Time.current)
    end
  end

  it 'deletes the course groups' do
    course

    expect { action }.to change { AccountService::Group.where(name: group_names).count }.from(group_names.size).to(0)
  end

  it 'retains the context of the soft-deleted course' do
    context = create(:'account_service/context')
    course.update!(context_id: context.id)

    action

    expect(AccountService::Context.exists?(context.id)).to be(true)
  end

  context 'course_code obfuscation' do
    let!(:now) { Time.current }

    it 'obfuscates the course code' do
      # Freeze the time when calling the action so that we can compare
      # the calculated course code hash that uses the current time.
      Timecop.freeze { action }

      expect(course.reload.course_code).to eq("#{code}-deleted-#{Digest::MD5.hexdigest(now.to_s)}")
    end
  end

  context 'when a course group has already been removed' do
    before do
      course
      AccountService::Group.find_by!(name: "course.#{code}.admins").destroy!
    end

    it 'does not raise an exception' do
      expect { action }.not_to raise_error
    end
  end
end
