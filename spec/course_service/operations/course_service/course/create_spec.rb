# frozen_string_literal: true

require 'spec_helper'

describe CourseService::Course::Create, type: :operation do
  subject(:course) { described_class.call(params) }

  let(:params) { {course_code: 'test_code', title: 'Test Course', description: 'Desc'} }
  let(:students_config) { {'description' => 'Students of course %s', 'grants' => []} }
  let(:course_groups) { {'students' => students_config} }
  let(:visitor_role) { AccountService::Role.resolve('course.visitor') }

  before { Xikolo.config.course_groups = course_groups }

  it 'persists the course and creates its account context and students group' do
    expect(course).to be_persisted
    expect(course).not_to be_changed
    expect(course.special_groups).to be_empty
    expect(AccountService::Context.find(course.context_id)).to have_attributes(
      parent: AccountService::Context.root,
      reference_uri: "urn:x-xikolo:course:course:#{course.course_code}"
    )
    expect(AccountService::Group.find_by!(name: course.students_group_name))
      .to have_attributes(description: "Students of course #{course.course_code}")
  end

  context 'with a configured teachers group' do
    let(:course_groups) do
      super().merge('teachers' => {'description' => 'Teachers of %s', 'grants' => grants})
    end
    let(:grants) { [{'role' => 'course.teacher', 'context' => 'course'}] }

    it 'creates the teachers group with a course-scoped role' do
      expect(course.special_groups).to eq(['teachers'])
      group = AccountService::Group.find_by!(name: "course.#{course.course_code}.teachers")
      expect(group.grants.sole).to have_attributes(
        role: AccountService::Role.resolve('course.teacher'), context_id: course.context_id
      )
      expect(AccountService::Grant.where(context_id: course.context_id, role: visitor_role)).to be_empty
    end

    context 'when the teachers group also has a global role' do
      let(:grants) { super() + [{'role' => 'account.tracer', 'context' => 'root'}] }

      it 'assigns both roles at their configured scope' do
        group = AccountService::Group.find_by!(name: "course.#{course.course_code}.teachers")

        expect(group.grants).to contain_exactly(
          have_attributes(role: AccountService::Role.resolve('course.teacher'), context_id: course.context_id),
          have_attributes(role: AccountService::Role.resolve('account.tracer'), context: AccountService::Context.root)
        )
      end
    end
  end

  context 'with invalid course parameters' do
    let(:params) { super().except(:description) }

    it { is_expected.not_to be_valid }
    it { is_expected.to be_changed }
  end

  context 'when the account service rejects a course group' do
    let(:course_groups) { {'invalid group' => students_config} }

    it 'rolls back the course and the account context' do
      expect { course }.not_to change(CourseService::Course, :count)
      expect(course.errors[:base]).to eq(['error creating group'])
      expect(AccountService::Context.exists?(reference_uri: "urn:x-xikolo:course:course:#{params[:course_code]}")).to be(false)
    end
  end

  context 'with a published course' do
    let(:params) { super().merge(start_date: 1.day.ago, end_date: 4.weeks.from_now, published: true) }

    it 'grants all users permission to visit the course' do
      expect(AccountService::Grant.where(context_id: course.context_id, role: visitor_role).sole.principal)
        .to eq(AccountService::Group.all_users)
    end

    context 'when the course is restricted to a group' do
      let(:group) { create(:'account_service/group') }
      let(:params) { super().merge(groups: [group.name]) }

      it 'grants permission to that group' do
        expect(AccountService::Grant.where(context_id: course.context_id, role: visitor_role).sole.principal).to eq(group)
      end
    end

    context 'when the course is restricted to an unknown group' do
      let(:params) { super().merge(groups: ['unknown.group']) }

      it 'rolls back the course' do
        expect { course }.not_to change(CourseService::Course, :count)
        expect(course.errors[:base]).to eq(['error granting role'])
      end
    end
  end
end
