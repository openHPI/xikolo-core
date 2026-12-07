# frozen_string_literal: true

require 'spec_helper'

describe Course::Admin::EnrollmentsController, type: :controller do
  let(:user) { create(:'account_service/user') }
  let(:permissions) { [] }
  let(:course) { create(:'course_service/course') }

  before do
    sign_in(user: user, permissions:)
  end

  describe 'DELETE destroy' do
    subject(:delete_enrollment) { delete :destroy, params: }

    let(:params) { {course_id: course['id'], user_id: user.id} }
    let!(:enrollment) { create(:'course_service/enrollment', course:, user:) }

    before do
      students = AccountService::Group.find_by!(name: course.students_group_name)
      create(:'account_service/membership', group: students, user:)
    end

    context 'without permission' do
      it 'does not archive the enrollment' do
        expect { delete_enrollment }.not_to change { enrollment.reload.deleted }
        expect(response).to redirect_to root_path
      end
    end

    context 'with permission' do
      let(:permissions) { %w[course.enrollment.delete course.content.access] }

      it 'unenrolls the user by deleting the corresponding enrollment' do
        expect(delete_enrollment).to redirect_to "/learn/#{course['id']}/enrollments"
        expect(flash[:notice]).to include 'User has been unenrolled successfully.'
        expect(enrollment.reload).to be_deleted
      end
    end
  end

  describe 'POST create' do
    subject(:create_enrollment) { post :create, params: }

    let(:params) { {} }

    context 'without permission' do
      let(:params) { {course_id: course['id']} }

      it { expect(create_enrollment).to redirect_to "/learn/#{course['course_code']}" }
    end

    context 'with permission' do
      let(:permissions) { %w[course.enrollment.create course.content.access] }

      context 'without user ID' do
        let(:params) { {course_id: course['id']} }

        it 'responds with an error' do
          expect(create_enrollment).to redirect_to "/learn/#{course['id']}/enrollments"
          expect(flash[:error]).to include 'Missing user ID. Please select a user before enrolling.'
          expect(course.enrollments).to be_empty
        end
      end

      context 'with user ID' do
        let(:params) { {course_id: course['id'], user_id: user.id} }

        it 'enrolls the user' do
          expect(create_enrollment).to redirect_to "/learn/#{course['id']}/enrollments"
          expect(flash[:notice]).to include 'User has been enrolled successfully.'
          expect(course.enrollments.active.exists?(user:)).to be(true)
        end
      end

      context 'when already enrolled to the course' do
        let(:params) { {course_id: course['id'], user_id: user.id} }

        before { create(:'course_service/enrollment', course:, user:) }

        it 'indicates that the user is already enrolled' do
          expect(create_enrollment).to redirect_to "/learn/#{course['id']}/enrollments"
          expect(flash[:notice]).to include 'You are already enrolled to this course.'
          expect(course.enrollments.active.where(user:).count).to eq(1)
        end
      end
    end
  end
end
