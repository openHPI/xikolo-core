# frozen_string_literal: true

require 'spec_helper'

RSpec.describe NotificationService::CourseWelcomeMailer, type: :mailer do
  subject(:mail) { described_class.welcome_mail(receiver, title: 'Ruby & Rails', text: markdown) }

  let(:receiver) do
    NotificationService::Resources::Receiver.new({'email' => 'learner@example.org', 'language' => 'de'})
  end
  let(:markdown) { 'Willkommen! [Zum Kurs](https://xikolo.de/courses/ruby)' }

  it 'renders the localized subject and course content in both formats' do
    html = Nokogiri::HTML(mail.html_part.decoded)

    expect(mail.to).to eq([receiver.email])
    expect(mail.subject).to eq('Danke für die Anmeldung: Ruby & Rails')
    expect(html.at_css('html')['lang']).to eq('de')
    expect(html.at_css('h1').text).to eq('Ruby & Rails')
    expect(html.at_css('a[href="https://xikolo.de/courses/ruby"]').text).to eq('Zum Kurs')
    expect(html.at_css('img[src*="logo-white"]')).to be_present
    expect(html.at_css('a[href="https://xikolo.de/preferences"]')).to be_present
    expect(html.at_css('img[src*="/mailers/newsletter/banner"]')).to be_nil
    expect(mail.text_part.decoded).to include(markdown)
  end
end
