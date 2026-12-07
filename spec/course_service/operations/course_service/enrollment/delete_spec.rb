# frozen_string_literal: true

require 'spec_helper'

describe CourseService::Enrollment::Delete, type: :operation do
  subject(:operation) { handler.call enrollment }

  let(:enrollment) { create(:'course_service/enrollment') }
  let(:handler) { described_class }
  let(:group) { AccountService::Group.find_by!(name: enrollment.course.students_group_name) }

  before do
    create(:'account_service/membership', user: enrollment.user, group:)
  end

  it 'deletes the membership' do
    expect { operation }.to change { group.memberships.exists?(user: enrollment.user) }.from(true).to(false)
  end

  it 'archives enrollment' do
    expect { operation }.to change { enrollment.reload.deleted }.from(false).to(true)
  end

  context 'when the account service cannot find the student group' do
    before { group.destroy! }

    it 'does not archive the enrollment' do
      expect { operation }.not_to change { enrollment.reload.deleted }.from(false)

      expect(operation.errors.size).to eq 1
      expect(operation.errors[:base]).to eq ['error deleting membership']
    end
  end
end
