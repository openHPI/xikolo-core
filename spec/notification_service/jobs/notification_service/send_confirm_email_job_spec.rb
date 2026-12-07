# frozen_string_literal: true

require 'spec_helper'

describe NotificationService::SendConfirmEmailJob, type: :job do
  let(:confirm_email_url) { 'https://xikolo.de/confirm_email' }
  let(:user) { create(:'account_service/user', language: user_language) }
  let(:email) { create(:'account_service/email', user:, address: 'john@theuniverse.com', confirmed: false) }
  let(:user_language) { 'en' }

  let(:payload) do
    {
      id: email.uuid,
      url: confirm_email_url,
      user_id: user.id,
    }
  end

  describe '#perform' do
    it 'sends an address confirmation mail' do
      described_class.perform_now(payload)

      expect(mail).to be_a(Mail::Message)
      expect(mail.to).to include('john@theuniverse.com')
      expect(mail.from).to eql(['no-reply@xikolo.de'])

      expect(conv_str(mail.html_part)).to be_present
      expect(conv_str(mail.html_part)).to include(confirm_email_url)

      expect(conv_str(mail.text_part)).to be_present
      expect(conv_str(mail.text_part)).to include(confirm_email_url)
    end

    context 'localization' do
      context 'for a German user' do
        let(:user_language) { 'de' }

        it 'has German text' do
          described_class.perform_now(payload)

          expect(mail.subject).to eq('Bitte Bestätigen Sie Ihre E-Mail')

          expect(conv_str(mail.html_part)).to include(
            'Sie bekommen diese E-Mail, da Sie eine neue E-Mail-Adresse zu Ihrem Konto bei Xikolo hinzugefügt haben.'
          )

          expect(conv_str(mail.text_part)).to include(
            'Sie bekommen diese E-Mail, da Sie eine neue E-Mail-Adresse zu Ihrem Konto bei Xikolo hinzugefügt haben.'
          )
        end
      end
    end
  end
end
