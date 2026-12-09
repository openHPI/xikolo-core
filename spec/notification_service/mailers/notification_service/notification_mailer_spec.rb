# frozen_string_literal: true

require 'spec_helper'

describe NotificationService::NotificationMailer, type: :mailer do
  subject(:message) { described_class.notification(receiver, 'news.announcement', payload) }

  let(:receiver) do
    NotificationService::Resources::Receiver.new({
      'id' => generate(:user_id),
      'email' => 'learner@example.org',
      'language' => 'de',
    })
  end
  let(:announcement_url) { Xikolo.base_url.join('notification_user_settings/disable?key=announcement&hash=example').to_s }
  let(:global_url) { Xikolo.base_url.join('notification_user_settings/disable?key=global&hash=example').to_s }
  let(:markdown) do
    <<~MARKDOWN
      Neue **Kurse**. [Zum Kurskatalog](#{Xikolo.base_url.join('courses')})

      ![Kursbild](#{Xikolo.base_url.join('uploads/course.jpg')})
    MARKDOWN
  end
  let(:payload) do
    {
      subject: {'en' => 'Platform news', 'de' => 'Neuigkeiten'},
      title: {'en' => 'News', 'de' => 'Kurse & Termine'},
      text: {'en' => 'The latest courses', 'de' => markdown},
      test: true,
      disable_link_local: announcement_url,
      disable_link_global: global_url,
      tracking_type: 'news',
    }
  end

  before do
    allow(Xikolo.config).to receive(:track_mails).and_return(true)
  end

  it 'delivers localized text and compiled HTML with tracking and inline styles' do
    delivered = message.deliver_now
    html = Nokogiri::HTML(delivered.html_part.decoded)

    expect(delivered.text_part.decoded).to include('Neue **Kurse**.')
    expect(html.at_css('img[src*="/mailers/newsletter/banner"]')).to be_present
    expect(html.at_css('h1').text).to eq('Kurse & Termine')
    expect(html.at_css('.newsletter-markdown strong').text).to eq('Kurse')
    expect(html.at_css('a[href*="/courses?"]')['href']).to include('tracking_user=', 'tracking_type=news')
    expect(html.at_css('img[alt="Kursbild"]')['style']).to include('max-width: 100%', 'height: auto')
    expect(html.at_css('.newsletter-footer a[href*="key=announcement"]')['style'])
      .to include('color: #ffffff', 'text-decoration: underline')
    homepage_link = html.at_css('a img[alt="Xikolo-Startseite"]').parent
    expect(homepage_link['href'].split('?').first).to eq(Xikolo.base_url.to_s)
  end

  context 'without unsubscribe URLs' do
    let(:announcement_url) { nil }
    let(:global_url) { nil }

    it 'links to notification settings' do
      html = Nokogiri::HTML(message.html_part.decoded)

      expect(message.header['List-Unsubscribe']).to be_nil
      expect(html.at_css('a[href*="/preferences"]').text).to eq('Benachrichtigungseinstellungen')
    end
  end
end
