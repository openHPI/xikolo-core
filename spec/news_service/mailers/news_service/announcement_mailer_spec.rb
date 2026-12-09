# frozen_string_literal: true

require 'spec_helper'

RSpec.describe NewsService::AnnouncementMailer, type: :mailer do
  describe '(email)' do
    subject(:mail) { described_class.call(message, user) }

    let(:message) { create(:'news_service/message') }
    let(:user) do
      account = create(:'account_service/user', primary_email_address: 'to@example.org')
      account.decorate.as_json.stringify_keys
    end

    it 'renders the headers correctly' do
      expect(mail.to).to eq(%w[to@example.org])
      expect(mail.from).to eq(%w[no-reply@xikolo.de])
      expect(mail.subject).to eq('English subject')
      expect(mail.header['List-Unsubscribe'].value).to include(
        'https://xikolo.de/notification_user_settings/disable?' \
        'email=to%40example.org',
        'key=announcement'
      )
    end

    it 'renders both formats and uses the shared design with automatic text direction' do
      html = Nokogiri::HTML(mail.html_part.decoded)
      directional_content = html.css('div[dir="auto"]').map {|element| element.text.squish }

      expect(directional_content).to include('Additional Information', 'Oh, you gonna like my news... LG')
      expect(mail.text_part.decoded).to include('Oh, you gonna like my news...')
      expect(html.at_css('img[src*="logo-white"]')).to be_present
      expect(html.at_css('img[src*="/mailers/newsletter/banner"]')).to be_nil
    end

    describe '(footer)' do
      subject(:mail) do
        described_class.call(message, user)
        ActionMailer::Base.deliveries.last
      end

      it 'contains disable links' do
        expect(mail.html_part.body.to_s).to match(%r{https://xikolo.de/notification_user_settings/disable\?email=to%40example.org.+key=announcement})
        expect(mail.html_part.body.to_s).to match(%r{https://xikolo.de/notification_user_settings/disable\?email=to%40example.org.+key=global})
      end
    end
  end
end
