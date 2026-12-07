# frozen_string_literal: true

require 'spec_helper'

describe NotificationService::SendPasswordResetEmailJob, type: :job do
  let(:user) { create(:'account_service/user', language:) }
  let(:language) { 'en' }
  let(:reset) { create(:'account_service/password_reset', user:) }
  let(:password_reset_url) { 'https://xikolo.de/reset_password' }

  let(:payload) do
    {
      user_id: user.id,
      token: reset.token,
      url: password_reset_url,
    }
  end

  before { user.primary_email.update!(address: 'john@example.de') }

  describe '#perform' do
    it 'sends a password reset mail' do
      described_class.perform_now(payload)

      expect(mail).to be_a(Mail::Message)
      expect(mail.to).to include('john@example.de')
      expect(mail.from).to eql(['no-reply@xikolo.de'])

      expect(conv_str(mail.html_part)).to be_present
      expect(conv_str(mail.html_part)).to include(password_reset_url)

      expect(conv_str(mail.text_part)).to be_present
      expect(conv_str(mail.text_part)).to include(password_reset_url)
    end

    it 'ignores resets for deleted users' do
      user.emails.destroy_all

      described_class.perform_now(payload)

      expect(mail).to be_nil
    end

    context 'localization' do
      context 'for a German user' do
        let(:language) { 'de' }

        it 'has German text' do
          described_class.perform_now(payload)

          expect(mail.subject)
            .to eq('Passwort zurücksetzen für Ihr Xikolo Benutzerkonto')

          expect(conv_str(mail.html_part))
            .to include('Klicken Sie den untenstehenden Button, um das Passwort nun zurückzusetzen.')

          expect(conv_str(mail.text_part))
            .to include('Klicken Sie den untenstehenden Button, um das Passwort nun zurückzusetzen.')
        end
      end
    end
  end
end
