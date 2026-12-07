# frozen_string_literal: true

require 'spec_helper'

RSpec.describe NotificationService::SendWelcomeEmailJob, type: :job do
  subject(:perform_job) do
    described_class.perform_now(user_id, confirmation_url)
  end

  let(:user_id) { user.id }
  let(:user) { create(:'account_service/user', completed_profile:) }
  let(:completed_profile) { true }
  let(:confirmation_url) { 'https://xikolo.de/welcome_email' }

  context 'when the user has an email' do
    before { user.primary_email.update!(address: 'john@example.de') }

    context 'when mandatory profile fields are completed' do
      it 'sends the welcome email with mandatory_fields=true' do
        mailer = instance_double(ActionMailer::MessageDelivery)

        allow(NotificationService::AccountMailer)
          .to receive(:welcome_email)
          .with(hash_including('email' => 'john@example.de'), true, confirmation_url)
          .and_return(mailer)

        expect(mailer).to receive(:deliver_now)

        perform_job
      end
    end

    context 'when mandatory profile fields are NOT completed' do
      let(:completed_profile) { false }

      it 'sends the welcome email with mandatory_fields=false' do
        mailer = instance_double(ActionMailer::MessageDelivery)

        allow(NotificationService::AccountMailer)
          .to receive(:welcome_email)
          .with(hash_including('email' => 'john@example.de'), false, confirmation_url)
          .and_return(mailer)

        expect(mailer).to receive(:deliver_now)

        perform_job
      end
    end
  end

  context 'when the user has no email' do
    before { user.emails.destroy_all }

    it 'does not send an email' do
      expect(NotificationService::AccountMailer).not_to receive(:welcome_email)
      perform_job
    end
  end

  context 'when the user does not exist' do
    let(:user_id) { SecureRandom.uuid }

    it 'does not send an email' do
      expect(NotificationService::AccountMailer).not_to receive(:welcome_email)

      expect do
        perform_job
      end.not_to raise_error
    end
  end
end
