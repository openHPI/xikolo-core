# frozen_string_literal: true

require 'spec_helper'

RSpec.describe NotificationService::SendCourseWelcomeEmailJob, type: :job do
  subject(:perform_job) { described_class.perform_now(payload) }

  let(:user) { create(:'account_service/user', language: 'de', preferences:, archived:) }
  let(:user_id) { user.id }
  let(:course) { create(:course, title: 'some title', welcome_mail:) }
  let(:welcome_mail) { 'welcome to this course' }
  let(:archived) { false }
  let(:preferences) { {} }
  let(:payload) { {user_id:, course_id: course.id} }

  describe '#perform' do
    context 'with deleted user' do
      let(:user_id) { SecureRandom.uuid }

      it 'does not raise and does not send email' do
        expect(NotificationService::CourseWelcomeMailer).not_to receive(:welcome_mail)
        expect { perform_job }.not_to raise_error
      end
    end

    context 'with archived receiver' do
      let(:archived) { true }

      it 'does not send email' do
        expect(NotificationService::CourseWelcomeMailer)
          .not_to receive(:welcome_mail)

        perform_job
      end
    end

    context 'with receiver without email' do
      before { user.emails.destroy_all }

      it 'does not send email' do
        expect(NotificationService::CourseWelcomeMailer).not_to receive(:welcome_mail)
        perform_job
      end
    end

    context 'with no welcome mail' do
      let(:welcome_mail) { '' }

      it 'does not send email' do
        expect(NotificationService::CourseWelcomeMailer).not_to receive(:welcome_mail)
        perform_job
      end
    end

    context 'with globally email disabled' do
      let(:preferences) { {'notification.email.global' => 'false'} }

      it 'does not send email' do
        expect(NotificationService::CourseWelcomeMailer).not_to receive(:welcome_mail)
        perform_job
      end
    end

    context 'with valid data' do
      it 'sends the course welcome email' do
        mail_delivery = instance_double(ActionMailer::MessageDelivery)

        allow(NotificationService::CourseWelcomeMailer)
          .to receive(:welcome_mail)
          .with(
            kind_of(NotificationService::Resources::Receiver),
            title: 'some title',
            text: 'welcome to this course'
          )
          .and_return(mail_delivery)

        expect(mail_delivery).to receive(:deliver_now!)

        perform_job
      end
    end
  end
end
