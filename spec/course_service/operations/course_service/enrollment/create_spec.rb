# frozen_string_literal: true

require 'spec_helper'

describe CourseService::Enrollment::Create, type: :operation do
  subject(:operation) { described_class.call user_id, course, params }

  let(:user_id) { create(:'account_service/user').id }
  let(:course) { create(:'course_service/course') }
  let(:params) { {} }

  let(:students) { AccountService::Group.find_by!(name: course.students_group_name) }

  it 'creates an enrollment' do
    expect(operation).to be_valid
    expect(operation).to be_persisted
  end

  it 'creates a membership' do
    expect { operation }.to change { students.memberships.exists?(user_id:) }.from(false).to(true)
  end

  it 'enqueues a welcome email job' do
    expect do
      operation
    end.to have_enqueued_job(
      NotificationService::SendCourseWelcomeEmailJob
    ).with(
        hash_including(user_id: user_id, course_id: course.id)
      )
  end

  context 'with an unknown user' do
    let(:user_id) { SecureRandom.uuid }

    it 'does not create the enrollment' do
      expect { operation }.not_to change(CourseService::Enrollment, :count).from(0)

      expect(operation.errors.size).to eq 1
      expect(operation.errors[:user]).not_to be_empty
    end

    it 'does not enqueue a welcome email job' do
      expect do
        operation
      end.not_to have_enqueued_job(NotificationService::SendCourseWelcomeEmailJob)
    end
  end

  context 'with group restrictions' do
    let(:group) { 'group.name' }
    let(:course) { create(:'course_service/course', groups: [group]) }

    context 'with user in group' do
      before do
        required_group = create(:'account_service/group', name: group)
        create(:'account_service/membership', group: required_group, user_id:)
      end

      it 'creates enrollment' do
        expect { operation }.to change(CourseService::Enrollment, :count).from(0).to(1)

        CourseService::Enrollment.last.tap do |enrollment|
          expect(enrollment.course_id).to eq course.id
          expect(enrollment.user_id).to eq user_id
        end
      end
    end

    context 'without user in group' do
      it 'does not create enrollment' do
        expect { operation }.not_to change(CourseService::Enrollment, :count).from(0)
      end

      it 'fails with course restriction' do
        expect(operation.errors[:base]).to eq ['access_restricted']
      end
    end
  end
end
